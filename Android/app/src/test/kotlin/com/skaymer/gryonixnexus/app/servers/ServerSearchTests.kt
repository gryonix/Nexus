package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import org.junit.jupiter.api.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ServerSearchTests {
    private val server = Deployment(
        id = "S-1",
        name = "Orion",
        topology = Topology.SINGLE_HOST,
        domain = "example.net",
        entry = HostEndpoint(host = "203.0.113.9", user = "root"),
        services = setOf(ServiceID.VAULTWARDEN, ServiceID.IMMICH),
    )

    @Test
    fun emptyQueryMatchesEverything() = assertTrue(ServerSearch.matches(server, "  "))

    @Test
    fun nameAndAddressIgnoreCase() {
        assertTrue(ServerSearch.matches(server, "orion"))
        assertTrue(ServerSearch.matches(server, "EXAMPLE.net"))
        assertTrue(ServerSearch.matches(server, "203.0.113"))
    }

    @Test
    fun serviceNameAndSiteAddress() {
        assertTrue(ServerSearch.matches(server, "vaultwarden"))
        assertTrue(ServerSearch.matches(server, "photos.example"))
    }

    @Test
    fun unrelatedTextDoesNotMatch() = assertFalse(ServerSearch.matches(server, "jellyfin"))
}
