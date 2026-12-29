package com.skaymer.gryonixnexus.app.mail

import com.skaymer.gryonixnexus.agentclient.AgentClient
import com.skaymer.gryonixnexus.agentclient.AgentTransport
import com.skaymer.gryonixnexus.agentcontrol.AgentInstallContext
import com.skaymer.gryonixnexus.agentcontrol.AgentMailMigration
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationStage
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import com.squareup.wire.Message
import gryonixnexusd.v1.MailMigrationEvent
import gryonixnexusd.v1.MailMigrationMailbox
import gryonixnexusd.v1.MailMigrationPassword
import gryonixnexusd.v1.MailMigrationPasswords
import gryonixnexusd.v1.MailMigrationState
import gryonixnexusd.v1.ServiceOperationPhase
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test

class MailMigrationViewModelTests {
    private class Agent : AgentTransport {
        var current = MailMigrationState(stage = gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_IDLE)
        var afterRun: MailMigrationState? = null
        val steps = mutableListOf<String>()

        override suspend fun unary(path: String, request: ByteArray): ByteArray = when {
            path.endsWith("GetMailMigration") -> current.encode()
            path.endsWith("TakeMailMigrationPasswords") -> {
                current = current.copy(passwords_seen = true)
                MailMigrationPasswords(passwords = listOf(MailMigrationPassword(address = "a@example.test", password = "abcd-efgh"))).encode()
            }
            path.endsWith("GetMailEngineAdmin") ->
                gryonixnexusd.v1.MailEngineAdmin(service_id = "stalwart", username = "admin@example.test", password = "s3cret").encode()
            else -> error("unscripted $path")
        }

        override fun serverStream(path: String, request: ByteArray): Flow<ByteArray> = flow {
            steps += path.substringAfterLast('/') + ":" + gryonixnexusd.v1.RunMailMigrationRequest.ADAPTER.decode(request).step.name
            val done = afterRun ?: current
            current = done
            emit(MailMigrationEvent(phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_PROGRESS, text = "working").encode())
            emit(MailMigrationEvent(phase = ServiceOperationPhase.SERVICE_OPERATION_PHASE_COMPLETED, state = done).encode())
        }
    }

    private fun state(stage: gryonixnexusd.v1.MailMigrationStage, seen: Boolean = false) = MailMigrationState(
        stage = stage,
        from_service_id = "mailcow",
        to_service_id = "stalwart",
        passwords_seen = seen,
        can_roll_back = stage == gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED,
        mailboxes = listOf(MailMigrationMailbox(address = "a@example.test", source_messages = 2, copied_messages = 2, verified = true)),
    )

    private fun server(services: Set<ServiceID>, usesAgent: Boolean = true) = Deployment(
        id = "S-1",
        name = "middle",
        topology = Topology.SINGLE_HOST,
        domain = "example.test",
        entry = HostEndpoint(host = "203.0.113.40", user = "root"),
        services = services,
        usesAgent = usesAgent,
    )

    private fun TestScope2.model(agent: Agent, adopted: MutableList<ServiceID> = mutableListOf()) = MailMigrationViewModel(
        scope = this,
        migration = { AgentMailMigration(AgentClient(agent)) },
        context = { AgentInstallContext(domain = "example.test") },
        adopt = { _, engine -> adopted += engine },
    )

    @Test
    fun `a server with a source engine and the agent can migrate`() {
        assertTrue(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.MAILCOW))))
        assertTrue(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.MAILU))))
        assertTrue(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.DOCKER_MAILSERVER))))
        assertTrue(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.STALWART))))
        assertFalse(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.NEXTCLOUD))))
        assertFalse(MailMigrationViewModel.canMigrate(server(setOf(ServiceID.MAILCOW), usesAgent = false)))
    }

    @Test
    fun `loading reads where the migration stands`() = runTest {
        val agent = Agent().apply { current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED) }
        val vm = model(agent)
        vm.load(server(setOf(ServiceID.MAILCOW)))
        runCurrent()
        assertEquals(MailMigrationStage.COPIED, vm.state.value.status.stage)
        assertTrue(vm.state.value.isLoaded)
    }

    @Test
    fun `finishing records the new engine in the deployment`() = runTest {
        val agent = Agent().apply {
            current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED, seen = true)
            afterRun = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED, seen = true)
        }
        val adopted = mutableListOf<ServiceID>()
        val vm = model(agent, adopted)
        val deployment = server(setOf(ServiceID.MAILCOW))
        vm.load(deployment)
        runCurrent()
        vm.finalize(deployment)
        runCurrent()
        assertEquals(listOf("RunMailMigration:MAIL_MIGRATION_STEP_FINALIZE"), agent.steps)
        assertEquals(listOf(ServiceID.STALWART), adopted)
        assertTrue(vm.state.value.status.canRollBack)
        assertFalse(vm.state.value.isBusy)
    }

    @Test
    fun `a refused finish records nothing`() = runTest {
        val agent = Agent().apply { current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED, seen = true) }
        val adopted = mutableListOf<ServiceID>()
        val vm = model(agent, adopted)
        val deployment = server(setOf(ServiceID.MAILCOW))
        vm.load(deployment)
        runCurrent()
        vm.finalize(deployment)
        runCurrent()
        assertTrue(adopted.isEmpty())
    }

    @Test
    fun `showing the passwords marks them seen`() = runTest {
        val agent = Agent().apply { current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_COPIED) }
        val vm = model(agent)
        val deployment = server(setOf(ServiceID.MAILCOW))
        vm.showPasswords(deployment)
        runCurrent()
        assertEquals("abcd-efgh", vm.state.value.passwords?.single()?.password)
        assertTrue(vm.state.value.status.passwordsSeen)
        vm.hidePasswords()
        assertNull(vm.state.value.passwords)
    }

    @Test
    fun `showing the admin login reads it and hiding forgets it`() = runTest {
        val agent = Agent().apply { current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_FINALIZED) }
        val vm = model(agent)
        vm.showAdminLogin(server(setOf(ServiceID.STALWART)))
        runCurrent()
        assertEquals("s3cret", vm.state.value.adminLogin?.password)
        vm.hideAdminLogin()
        assertNull(vm.state.value.adminLogin)
    }

    @Test
    fun `a second press while busy is ignored`() = runTest {
        val agent = Agent().apply { current = state(gryonixnexusd.v1.MailMigrationStage.MAIL_MIGRATION_STAGE_STARTED) }
        val vm = model(agent)
        val deployment = server(setOf(ServiceID.MAILCOW))
        vm.copy(deployment)
        vm.copy(deployment)
        runCurrent()
        assertEquals(1, agent.steps.size)
    }

    @Test
    fun `the source engine comes from the server until a migration names it`() = runTest {
        val vm = model(Agent())
        assertEquals(ServiceID.MAILU, vm.sourceOf(server(setOf(ServiceID.MAILU))))
        assertNotNull(vm.state.value)
    }
}

private typealias TestScope2 = kotlinx.coroutines.CoroutineScope
