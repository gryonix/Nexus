package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.agentclient.AgentError
import com.skaymer.gryonixnexus.agentclient.ServiceAccessReport
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.ServiceRegistry
import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.servercontrol.AccessMode
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test

@OptIn(ExperimentalCoroutinesApi::class)
class HomeOnlyAccessTests {
    private val deployment = Deployment(
        id = "S-1", name = "pair", topology = Topology.SINGLE_HOST, domain = "example.test",
        entry = HostEndpoint(host = "203.0.113.40", user = "root"),
        services = setOf(ServiceID.VAULTWARDEN),
    )
    private val service = ServiceRegistry.all.first { it.id == ServiceID.VAULTWARDEN }
    private val report = ServiceAccessReport("vaultwarden", inSync = true, problems = emptyList(), localNames = emptyMap())

    @Test
    fun `one call carries the mode and the service's hosts`() = runTest {
        val saved = mutableListOf<Deployment>()
        val calls = mutableListOf<Pair<String, AccessMode>>()
        val hosts = mutableListOf<List<String>>()
        val controller = HomeOnlyController(
            scope = this,
            persist = { saved += it },
            reprovision = {},
            guardHost = { _, _, _ -> error("the old path must stay unused") },
            applyAccess = { _, id, mode, h, _ -> calls += id to mode; hosts += h; report },
        )
        controller.setAccess(deployment, service, AccessMode.HOME_ONLY)
        advanceUntilIdle()
        assertEquals(listOf("vaultwarden" to AccessMode.HOME_ONLY), calls)
        assertTrue(hosts.single().contains("vault.example.test"))
        assertEquals(AccessMode.HOME_ONLY, AccessMode.of(service.id, saved.single()))
        assertEquals(report, controller.reports.value[service.id])
        assertNull(controller.failures.value[service.id])
        assertTrue(controller.applying.value.isEmpty())
    }

    @Test
    fun `an agent without the call falls back to the old steps`() = runTest {
        val guards = mutableListOf<Triple<String, Boolean, Boolean>>()
        val controller = HomeOnlyController(
            scope = this,
            persist = {},
            reprovision = {},
            guardHost = { _, host, clearing -> guards += Triple(host, clearing, true) },
            applyAccess = { _, _, _, _, _ -> throw AgentError.Rpc("unimplemented", "unknown method SetAccess") },
        )
        controller.setAccess(deployment, service, AccessMode.HOME_AND_VPN)
        advanceUntilIdle()
        assertEquals(listOf(Triple("vault.example.test", true, true)), guards)
        assertNull(controller.failures.value[service.id])
    }

    @Test
    fun `a failed call is told to the person`() = runTest {
        val controller = HomeOnlyController(
            scope = this,
            persist = {},
            reprovision = {},
            guardHost = { _, _, _ -> },
            applyAccess = { _, _, _, _, _ -> throw AgentError.Rpc("internal", "caddy refused") },
        )
        controller.setAccess(deployment, service, AccessMode.HOME_ONLY)
        advanceUntilIdle()
        assertEquals(HomeOnlyController.Failure.Told("caddy refused"), controller.failures.value[service.id])
    }
}
