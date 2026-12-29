package com.skaymer.gryonixnexus.catalog

import com.skaymer.gryonixnexus.catalog.services.PackagedAudioPower
import com.skaymer.gryonixnexus.catalog.services.ShairportSyncOptions.SpeakerPower
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class PackagedAudioPowerTest {
    private fun power(options: String) = PackagedAudioPower.speakerPower(ServiceSettings(powerOptions = options))

    @Test
    fun `the players parse the options like the agent`() {
        assertEquals(SpeakerPower(false, false, 120), power(""))
        assertEquals(SpeakerPower(true, true, 600), power("power_on_connect=yes;power_off_disconnect=yes;power_off_delay=600"))
        assertEquals(120, power("power_off_delay=5;power_on_connect=maybe").offDelay)
        assertFalse(power("power_on_connect=maybe").onConnect)
    }

    @Test
    fun `only the players of the speaker power it`() {
        assertTrue(PackagedAudioPower.POWERING.containsAll(
            listOf(ServiceID.RASPOTIFY, ServiceID.SNAPCLIENT, ServiceID.UPMPDCLI, ServiceID.BLUEALSA, ServiceID.ODIO)))
        assertFalse(ServiceID.SNAPSERVER in PackagedAudioPower.POWERING)
    }
}
