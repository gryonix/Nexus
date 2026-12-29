package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.catalog.isOnForKey
import com.skaymer.gryonixnexus.catalog.valueForKey
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import kotlin.test.assertEquals
import kotlin.test.assertSame
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test

class AppSettingsSyncTests {
    private val deployment = Deployment(
        id = "alpha",
        name = "alpha",
        topology = Topology.SINGLE_HOST,
        entry = HostEndpoint(host = "203.0.113.1", port = 22, user = "root"),
    )

    @Test
    fun theServerValueReplacesThisDevicesCopy() {
        val adopted = AppSettingsSync.adopting(mapOf("adguard_doh" to "true", "adguard_query_log" to "false"), deployment)
        assertTrue(adopted.serviceSettings.isOnForKey("adguard_doh"))
        assertEquals("false", adopted.serviceSettings.valueForKey("adguard_query_log"))
    }

    @Test
    fun unknownKeysAndSecretsAreIgnored() {
        val adopted = AppSettingsSync.adopting(
            mapOf("made_up_key" to "x", "vaultwarden_smtp_password" to "hunter2"), deployment,
        )
        assertSame(deployment, adopted)
    }
}
