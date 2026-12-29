package com.skaymer.gryonixnexus.agentcontrol

import com.skaymer.gryonixnexus.agentclient.AgentClient
import com.skaymer.gryonixnexus.agentclient.AgentError
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.ServerControlError
import gryonixnexusd.v1.MailEngineAdmin
import gryonixnexusd.v1.MailMigrationEvent
import gryonixnexusd.v1.MailMigrationMailbox as WireMailbox
import gryonixnexusd.v1.MailMigrationPassword as WirePassword
import gryonixnexusd.v1.MailMigrationPasswords
import gryonixnexusd.v1.MailMigrationState
import gryonixnexusd.v1.MailMigrationStep
import gryonixnexusd.v1.RunMailMigrationRequest
import gryonixnexusd.v1.ServiceOperationPhase
import kotlinx.coroutines.test.runTest
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test

/** The Kotlin twin of `AgentMailMigrationTests` */
class AgentMailMigrationTest {
    private fun state(
        stage: gryonixnexusd.v1.MailMigrationStage,
        verified: Boolean = true,
        seen: Boolean = false,
    ) = MailMigrationState(
        stage = stage,
        from_service_id = "mailcow",
        to_service_id = "stalwart",
        passwords_seen = seen,
        can_roll_back = stage == gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED,
        mailboxes = listOf(
            WireMailbox(
                address = "a@example.com",
                source_messages = 5,
                copied_messages = if (verified) 5 else 3,
                verified = verified,
            ),
        ),
    )

    @Test
    fun `an idle host has nothing to press`() {
        val status = MailMigrationState().toStatus()
        assertEquals(MailMigrationStage.IDLE, status.stage)
        assertFalse(status.canCopy)
        assertFalse(status.canFinalize)
        assertFalse(status.canAbandon)
    }

    @Test
    fun `finish needs a verified copy and seen passwords`() {
        val started = gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_STARTED
        val copied = gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED
        val finalized = gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED
        assertFalse(state(started, seen = true).toStatus().canFinalize)
        assertFalse(state(copied, seen = false).toStatus().canFinalize)
        assertTrue(state(copied, seen = true).toStatus().canFinalize)
        assertFalse(state(finalized, seen = true).toStatus().canFinalize)
    }

    @Test
    fun `a finalized migration can roll back but not be cancelled`() {
        val status = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED, seen = true).toStatus()
        assertTrue(status.canRollBack)
        assertFalse(status.canAbandon)
        assertFalse(status.canCopy)
    }

    @Test
    fun `the mailboxes carry their counts`() {
        val status = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_STARTED, verified = false).toStatus()
        assertEquals(5, status.mailboxes.first().sourceMessages)
        assertEquals(3, status.mailboxes.first().copiedMessages)
        assertFalse(status.allVerified)
        assertTrue(state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED).toStatus().allVerified)
    }

    @Test
    fun `the engines mail can move between`() {
        assertEquals(
            setOf(ServiceID.MAILCOW, ServiceID.MAILU, ServiceID.DOCKER_MAILSERVER, ServiceID.STALWART),
            AgentMailMigration.ENGINES.toSet(),
        )
        assertEquals(ServiceID.STALWART, AgentMailMigration.ADMIN_ENGINE)
        for (old in AgentMailMigration.ENGINES) {
            assertEquals(AgentMailMigration.ENGINES.toSet() - old, AgentMailMigration.targetsFrom(old).toSet())
        }
    }

    @Test
    fun `a run sends the step and reports progress and the final state`() = runTest {
        val transport = FakeAgentTransport()
        transport.stream(
            "MailMigration/RunMailMigration",
            MailMigrationEvent(phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_STARTED),
            MailMigrationEvent(phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_PROGRESS, text = "copying a@example.com"),
            MailMigrationEvent(
                phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_PROGRESS,
                mailbox = "a@example.com",
                done = 3,
                total = 5,
            ),
            MailMigrationEvent(
                phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_COMPLETED,
                state = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED),
            ),
        )
        val updates = mutableListOf<MailMigrationProgress>()
        val status = AgentMailMigration(AgentClient(transport))
            .run(MailMigrationAction.COPY, ServiceID.MAILCOW, ServiceID.STALWART) { updates += it }

        assertEquals(listOf("/gryonixnexusd.v1.MailMigration/RunMailMigration"), transport.paths)
        val sent = RunMailMigrationRequest.ADAPTER.decode(transport.calls.first().second)
        assertEquals(MailMigrationStep.MAIL_MIGRATION_STEP_COPY, sent.step)
        assertEquals("mailcow", sent.from_service_id)
        assertEquals("stalwart", sent.to_service_id)
        assertEquals(MailMigrationStage.COPIED, status.stage)
        assertEquals(2, updates.size)
        assertEquals(3, updates.last().done)
        assertEquals(5, updates.last().total)
    }

    @Test
    fun `the engine's admin login comes back`() = runTest {
        val transport = FakeAgentTransport()
        transport.reply(
            "MailMigration/GetMailEngineAdmin",
            MailEngineAdmin(service_id = "stalwart", username = "admin@example.com", password = "s3cret"),
        )
        val login = AgentMailMigration(AgentClient(transport)).engineAdmin()
        assertEquals(MailEngineAdminLogin("admin@example.com", "s3cret"), login)
    }

    @Test
    fun `the new passwords come back as rows`() = runTest {
        val transport = FakeAgentTransport()
        transport.reply(
            "MailMigration/TakeMailMigrationPasswords",
            MailMigrationPasswords(passwords = listOf(WirePassword(address = "a@example.com", password = "abcd-efgh"))),
        )
        val rows = AgentMailMigration(AgentClient(transport)).passwords()
        assertEquals(listOf(MailMigrationPassword("a@example.com", "abcd-efgh")), rows)
    }

    @Test
    fun `a refusal surfaces the agents own words`() = runTest {
        val transport = FakeAgentTransport()
        transport.fail("MailMigration/RunMailMigration", AgentError.Rpc("failed_precondition", "copy the mail and check it before finalizing"))
        val error = runCatching {
            AgentMailMigration(AgentClient(transport)).run(MailMigrationAction.FINALIZE, ServiceID.MAILCOW, ServiceID.STALWART)
        }.exceptionOrNull()
        assertTrue(error is ServerControlError.CommandFailed, "got $error")
        assertTrue(error.message.orEmpty().contains("copy the mail"), error.message)
    }
}
