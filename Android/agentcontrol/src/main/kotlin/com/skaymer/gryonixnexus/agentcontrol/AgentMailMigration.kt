package com.skaymer.gryonixnexus.agentcontrol

import com.skaymer.gryonixnexus.agentclient.AgentClient
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.DKIMRecord
import gryonixnexusd.v1.MailMigrationState
import gryonixnexusd.v1.MailMigrationStep
import gryonixnexusd.v1.ServiceOperationPhase

/** Where a mail migration stands */
enum class MailMigrationStage { IDLE, STARTED, COPIED, FINALIZED }

data class MailMigrationMailbox(
    val address: String,
    val sourceMessages: Long,
    val copiedMessages: Long,
    val verified: Boolean,
    val detail: String,
)

data class MailMigrationPassword(val address: String, val password: String)

data class MailEngineAdminLogin(val username: String, val password: String)

data class MailMigrationStatus(
    val stage: MailMigrationStage = MailMigrationStage.IDLE,
    val from: String = "",
    val to: String = "",
    val mailboxes: List<MailMigrationMailbox> = emptyList(),
    val passwordsSeen: Boolean = false,
    val canRollBack: Boolean = false,
) {
    /** Every mailbox matches the old engine */
    val allVerified: Boolean get() = mailboxes.isNotEmpty() && mailboxes.all { it.verified }

    val canCopy: Boolean get() = stage == MailMigrationStage.STARTED || stage == MailMigrationStage.COPIED
    val canFinalize: Boolean get() = stage == MailMigrationStage.COPIED && passwordsSeen
    val canAbandon: Boolean get() = stage == MailMigrationStage.STARTED || stage == MailMigrationStage.COPIED

    companion object {
        val IDLE = MailMigrationStatus()
    }
}

enum class MailMigrationAction(internal val wire: MailMigrationStep) {
    START(MailMigrationStep.MAIL_MIGRATION_STEP_START),
    COPY(MailMigrationStep.MAIL_MIGRATION_STEP_COPY),
    FINALIZE(MailMigrationStep.MAIL_MIGRATION_STEP_FINALIZE),
    ROLLBACK(MailMigrationStep.MAIL_MIGRATION_STEP_ROLLBACK),
    ABANDON(MailMigrationStep.MAIL_MIGRATION_STEP_ABANDON),
}

/** A line the migration reports while it works */
data class MailMigrationProgress(val text: String, val mailbox: String, val done: Long, val total: Long)

class AgentMailMigration(
    private val client: AgentClient,
    private val gate: AgentChannelGate? = null,
) {
    suspend fun status(): MailMigrationStatus =
        agentFailure("mail migration") { gate.gated { client.mailMigration() } }.toStatus()

    /** The login of the engine's own web admin */
    suspend fun engineAdmin(service: ServiceID = ADMIN_ENGINE): MailEngineAdminLogin =
        agentFailure("mail migration") { gate.gated { client.mailEngineAdmin(service.rawValue) } }
            .let { MailEngineAdminLogin(it.username, it.password) }

    /** The passwords of the new mailboxes */
    suspend fun passwords(): List<MailMigrationPassword> =
        agentFailure("mail migration") { gate.gated { client.takeMailMigrationPasswords() } }
            .map { MailMigrationPassword(it.address, it.password) }

    suspend fun dkimRecords(engine: ServiceID): List<DKIMRecord> = AgentDkimOperations(client, gate).fetchRecords(engine.rawValue)

    suspend fun run(
        action: MailMigrationAction,
        from: ServiceID,
        to: ServiceID,
        onProgress: (MailMigrationProgress) -> Unit = {},
    ): MailMigrationStatus {
        var finished: MailMigrationStatus? = null
        agentFailure("mail migration") {
            client.runMailMigration(action.wire, from.rawValue, to.rawValue).collect { event ->
                when (event.phase) {
                    ServiceOperationPhase.SERVICE_OPERATION_PHASE_PROGRESS ->
                        onProgress(MailMigrationProgress(event.text, event.mailbox, event.done, event.total))
                    ServiceOperationPhase.SERVICE_OPERATION_PHASE_COMPLETED ->
                        finished = (event.state ?: MailMigrationState()).toStatus()
                    else -> Unit
                }
            }
        }
        return finished ?: status()
    }

    suspend fun installTrial(engine: ServiceID, context: AgentInstallContext, onChunk: (String) -> Unit) {
        AgentInstallOperations(client, gate).install(engine, context.copy(staging = true), onChunk = onChunk)
    }

    companion object {
        val ENGINES: List<ServiceID> =
            listOf(ServiceID.MAILCOW, ServiceID.MAILU, ServiceID.DOCKER_MAILSERVER, ServiceID.STALWART)

        /** The engine whose web admin login the agent keeps */
        val ADMIN_ENGINE: ServiceID = ServiceID.STALWART

        /** The engines mail can be moved to from this one */
        fun targetsFrom(old: ServiceID): List<ServiceID> = ENGINES.filter { it != old }
    }
}

internal fun MailMigrationState.toStatus(): MailMigrationStatus = MailMigrationStatus(
    stage = when (stage) {
        gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_STARTED -> MailMigrationStage.STARTED
        gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED -> MailMigrationStage.COPIED
        gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED -> MailMigrationStage.FINALIZED
        else -> MailMigrationStage.IDLE
    },
    from = from_service_id,
    to = to_service_id,
    mailboxes = mailboxes.map {
        MailMigrationMailbox(it.address, it.source_messages, it.copied_messages, it.verified, it.detail)
    },
    passwordsSeen = passwords_seen,
    canRollBack = can_roll_back,
)
