package com.skaymer.gryonixnexus.app.ui

import com.skaymer.gryonixnexus.catalog.ServiceID
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test

/** Which channels the post-quantum page lists */
class PostQuantumChannelTests {
    @Test
    fun aServerWithoutServicesListsNothing() {
        assertTrue(PostQuantumChannel.channels(emptySet()).isEmpty())
    }

    @Test
    fun eachServiceAddsItsOwnChannel() {
        val rows = PostQuantumChannel.channels(setOf(ServiceID.WIREGUARD_VPN, ServiceID.XRAY_REALITY))
        assertEquals(
            listOf(PostQuantumChannel.HTTPS, PostQuantumChannel.WIREGUARD, PostQuantumChannel.REALITY),
            rows,
        )
    }

    @Test
    fun theMeshAppearsForHeadscaleAndForTailscale() {
        assertTrue(PostQuantumChannel.MESH in PostQuantumChannel.channels(setOf(ServiceID.HEADSCALE)))
        assertTrue(PostQuantumChannel.MESH in PostQuantumChannel.channels(setOf(ServiceID.TAILSCALE_NODE)))
    }

    @Test
    fun realityIsProtectedOnlyWhileItsSwitchIsOn() {
        val off = PostQuantumChannel.channels(setOf(ServiceID.XRAY_REALITY), realityOn = false)
        val on = PostQuantumChannel.channels(setOf(ServiceID.XRAY_REALITY), realityOn = true)
        assertTrue(PostQuantumChannel.REALITY in off && PostQuantumChannel.REALITY_QUANTUM !in off)
        assertTrue(PostQuantumChannel.REALITY_QUANTUM in on && PostQuantumChannel.REALITY !in on)
    }

    @Test
    fun onlyPlainRealityAndTheMeshAreClassical() {
        val classical = PostQuantumChannel.entries.filterNot { it.isProtected }
        assertEquals(listOf(PostQuantumChannel.REALITY, PostQuantumChannel.MESH), classical)
        assertFalse(PostQuantumChannel.HTTPS in classical)
    }
}
