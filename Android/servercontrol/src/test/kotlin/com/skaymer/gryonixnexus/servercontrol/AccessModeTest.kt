package com.skaymer.gryonixnexus.servercontrol

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.Topology
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class AccessModeTest {
    private val id = ServiceID.NEXTCLOUD
    private val base = Deployment(
        id = "A", name = "R", topology = Topology.VPS_RELAY_WITH_HOME_BACKEND,
        entry = HostEndpoint("203.0.113.10", user = "server-user"), homeWGAddress = "10.8.0.2",
    )

    @Test
    fun switchesMapToModes() {
        assertEquals(AccessMode.INTERNET, AccessMode.of(homeOnly = false, noVPN = false))
        assertEquals(AccessMode.INTERNET, AccessMode.of(homeOnly = false, noVPN = true))
        assertEquals(AccessMode.HOME_AND_VPN, AccessMode.of(homeOnly = true, noVPN = false))
        assertEquals(AccessMode.HOME_ONLY, AccessMode.of(homeOnly = true, noVPN = true))
    }

    @Test
    fun everyModeRoundTripsThroughTheSwitches() {
        for (mode in AccessMode.entries) {
            assertEquals(mode, AccessMode.of(id, mode.applied(id, base)))
        }
    }

    @Test
    fun internetClearsBothSwitches() {
        val closed = AccessMode.HOME_ONLY.applied(id, base)
        assertTrue(id in closed.homeOnlyServices && id in closed.homeOnlyNoVPN)
        val open = AccessMode.INTERNET.applied(id, closed)
        assertFalse(id in open.homeOnlyServices || id in open.homeOnlyNoVPN)
    }

    @Test
    fun otherServicesAreLeftAlone() {
        val other = AccessMode.HOME_ONLY.applied(ServiceID.VAULTWARDEN, base)
        assertEquals(AccessMode.INTERNET, AccessMode.of(id, other))
        assertEquals(AccessMode.INTERNET, AccessMode.of(id, AccessMode.HOME_AND_VPN.applied(ServiceID.VAULTWARDEN, other)))
    }
}
