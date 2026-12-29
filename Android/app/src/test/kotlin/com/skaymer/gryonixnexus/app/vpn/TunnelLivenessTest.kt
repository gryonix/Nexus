package com.skaymer.gryonixnexus.app.vpn

import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test

class TunnelLivenessTest {
    private val upAt = 1_000_000L

    @Test
    fun aFreshTunnelGetsTimeForItsFirstHandshake() {
        assertTrue(TunnelLiveness.answering(0L, upAt, upAt + 10_000))
        assertFalse(TunnelLiveness.answering(0L, upAt, upAt + TunnelLiveness.FIRST_ANSWER_MILLIS))
    }

    @Test
    fun aStaleHandshakeMeansTheServerIsNotAnswering() {
        val handshake = upAt + 5_000
        assertTrue(TunnelLiveness.answering(handshake, upAt, handshake + 150_000))
        assertFalse(TunnelLiveness.answering(handshake, upAt, handshake + TunnelLiveness.STALE_MILLIS))
    }
}
