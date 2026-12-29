package com.skaymer.gryonixnexus.catalog

import com.skaymer.gryonixnexus.catalog.services.ShairportSyncOptions
import com.skaymer.gryonixnexus.catalog.services.ShairportSyncService
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class ShairportSyncTest {
    private fun context(settings: ServiceSettings) =
        ServiceContext(domain = "example.com", sshUser = "admin", settings = settings)

    private fun compose(settings: ServiceSettings) =
        ShairportSyncService().composeFile(context(settings))!!.composeContents

    @Test
    fun `options become a config and bad values are dropped`() {
        val options = "interpolation=soxr;output_rate=44100;audio_backend_latency_offset_in_seconds=-0.15;" +
            "volume_range_db=500;mixer_control_name=PCM;output_format=S16\";x;session_timeout=1e3"
        assertEquals(
            "general = {\n  interpolation = \"soxr\";\n  audio_backend_latency_offset_in_seconds = -0.15;\n};\n" +
                "alsa = {\n  mixer_control_name = \"PCM\";\n  output_rate = 44100;\n};\n",
            ShairportSyncOptions.configContents(context(ServiceSettings(shairportOptions = options))),
        )
        assertEquals("interpolation=soxr;output_rate=44100",
            ShairportSyncOptions.text(mapOf("output_rate" to "44100", "interpolation" to "soxr", "session_timeout" to "")))
    }

    @Test
    fun `the mode picks the image tag`() {
        assertTrue(compose(ServiceSettings()).contains("mikebrady/shairport-sync:latest"))
        assertTrue(compose(ServiceSettings(shairportMode = "airplay1")).contains("mikebrady/shairport-sync:classic"))
    }

    @Test
    fun `the name cannot break the command line`() {
        val text = compose(ServiceSettings(shairportName = "A\"$(x)`b\\", shairportOutput = "hw:0;rm"))
        assertTrue(text.contains("-a \"A(x)b\""), text)
        assertTrue(text.contains("-d plughw:0rm"), text)
        assertTrue(compose(ServiceSettings(shairportName = "\"", shairportOutput = ";"))
            .contains("-a \"gryonix\" -o alsa -- -d default"))
    }

    @Test
    fun `it is home only, has no backup and keeps its ports off the relay`() {
        val service = ShairportSyncService()
        val ctx = context(ServiceSettings())
        assertTrue(service.requiresHomeMachine)
        assertNull(service.actions(ctx).backup)
        assertNull(service.webIngress(ctx))
        assertEquals(listOf(80), ForwardedPorts.tcp(listOf(service), ctx))
        assertEquals(16, service.firewallPorts(ctx).size)
    }

    @Test
    fun `HDMI volume forces the slider off and shares the metadata pipe`() {
        val settings = ServiceSettings(shairportOutput = "hw:CARD=vc4hdmi0,DEV=0", shairportOptions = "cec_volume=yes;cec_volume_min=5;cec_volume_max=60")
        val usb = settings.copy(shairportOutput = "hw:CARD=T8,DEV=0")
        assertEquals("general = {\n};\nalsa = {\n  buffer_size = 9600;\n  period_size = 1200;\n};\n", ShairportSyncOptions.configContents(context(usb)))
        assertEquals("general = {\n  ignore_volume_control = \"yes\";\n};\nalsa = {\n};\nmetadata = {\n  enabled = \"yes\";\n  include_cover_art = \"no\";\n  pipe_name = \"/run/shairport-sync/metadata\";\n  pipe_timeout = 5000;\n};\n" + SESSION, ShairportSyncOptions.configContents(context(settings)))
        assertEquals("general = {\n};\nalsa = {\n};\n",
            ShairportSyncOptions.configContents(context(ServiceSettings(shairportOptions = "cec_volume=no"))))
        assertTrue(compose(settings).contains(":/etc/shairport-sync.conf:ro\n      - /run/shairport-sync:/run/shairport-sync\n      - /run/gryonixnexus/speaker-power:/run/speaker-power\n"), compose(settings))
        assertEquals(ShairportSyncOptions.CecVolume(true, 5, 60), ShairportSyncOptions.cecVolume(context(settings)))
    }

    private val SESSION = "sessioncontrol = {\n  run_this_before_entering_active_state = \"/bin/sh -c 'echo on > /run/speaker-power/airplay'\";\n" +
        "  run_this_after_exiting_active_state = \"/bin/sh -c 'echo off > /run/speaker-power/airplay'\";\n  active_state_timeout = 10.0;\n};\n"

    private fun power(options: String, output: String = "hw:CARD=T8,DEV=0") =
        ShairportSyncOptions.speakerPower(context(ServiceSettings(shairportOutput = output, shairportOptions = options)))

    @Test
    fun `the power options are parsed like the agent`() {
        assertEquals(ShairportSyncOptions.SpeakerPower(false, false, 120), power(""))
        assertEquals(ShairportSyncOptions.SpeakerPower(true, true, 300), power("power_on_connect=yes;power_off_disconnect=yes;power_off_delay=300"))
        assertEquals(120, power("power_off_delay=5;power_on_connect=maybe").offDelay)
        assertFalse(power("power_on_connect=maybe").onConnect)
        assertTrue(power("cec_volume=yes", "hw:CARD=vc4hdmi0,DEV=0").onConnect)
        assertFalse(power("cec_volume=yes;power_on_connect=no", "hw:CARD=vc4hdmi0,DEV=0").onConnect)
    }

    @Test
    fun `the player reports sessions only when a power switch is on`() {
        assertEquals("general = {\n};\nalsa = {\n  buffer_size = 9600;\n  period_size = 1200;\n};\n" + SESSION, config("power_on_connect=yes"))
        assertFalse(config("power_on_connect=no;power_off_disconnect=no").contains("sessioncontrol"))
        assertTrue(compose(ServiceSettings(shairportOptions = "power_off_disconnect=yes"))
            .contains("- /run/gryonixnexus/speaker-power:/run/speaker-power"))
    }

    private fun config(options: String, output: String = "hw:CARD=T8,DEV=0") =
        ShairportSyncOptions.configContents(context(ServiceSettings(shairportOutput = output, shairportOptions = options)))

    @Test
    fun `a plug buffer never drops below a tenth`() {
        val key = "audio_backend_buffer_desired_length_in_seconds"
        assertTrue(config("$key=0.03").contains("  $key = 0.1;\n"))
        assertTrue(config("$key=0.3").contains("= 0.3;\n"))
        assertTrue(config("$key=0.03", "default").contains("= 0.03;\n"))
    }

    @Test
    fun `a hardware mixer never gets a positive loudest volume`() {
        val positive = config("mixer_control_name=PCM;volume_max_db=24")
        assertFalse(positive.contains("volume_max_db"), positive)
        assertTrue(positive.contains("mixer_control_name = \"PCM\";"))
        assertTrue(config("mixer_control_name=PCM;volume_max_db=-6").contains("volume_max_db = -6;"))
    }

    @Test
    fun `software volume clamps the loudest volume to zero`() {
        assertTrue(config("volume_max_db=24").contains("volume_max_db = 0;"))
        assertTrue(config("volume_max_db=-3").contains("volume_max_db = -3;"))
        val chosen = context(ServiceSettings(shairportOptions = "mixer_control_name=PCM"))
        assertEquals("PCM", ShairportSyncOptions.mixerControl(chosen))
    }

    @Test
    fun `the hub Spotify keys never contradict each other`() {
        val hardware = ShairportSyncService.hubSpotifyOutput("hw:CARD=T8,DEV=0", "PCM", "softvol")
        assertEquals(mapOf("device" to "plughw:CARD=T8,DEV=0", "control" to "hw:CARD=T8", "mixer" to "PCM", "volume_controller" to "alsa"), hardware)
        val software = ShairportSyncService.hubSpotifyOutput("hw:CARD=T8,DEV=0", "", "alsa")
        assertEquals(mapOf("device" to "plughw:CARD=T8,DEV=0", "control" to "", "mixer" to "", "volume_controller" to "softvol"), software)
        val hdmi = ShairportSyncService.hubSpotifyOutput("hdmi:CARD=vc4hdmi0,DEV=0", "PCM", "none")
        assertEquals(mapOf("device" to "hdmi:CARD=vc4hdmi0,DEV=0", "control" to "", "mixer" to "", "volume_controller" to "none"), hdmi)
        assertEquals("", ShairportSyncService.hubSpotifyOutput("default", "", "")["device"])
        assertEquals("hw:2", ShairportSyncService.hubSpotifyOutput("hw:2,0", "PCM", "")["control"])
        assertEquals("hw:CARD=T8,DEV=0", ShairportSyncService.listedDevice("plughw:CARD=T8,DEV=0"))
        assertEquals("default", ShairportSyncService.listedDevice(""))
    }

    @Test
    fun `a card is found by id or number`() {
        assertEquals("T8", ShairportSyncService.cardReference("plughw:CARD=T8,DEV=0"))
        assertEquals("card1", ShairportSyncService.cardReference("hw:1,0"))
        assertNull(ShairportSyncService.cardReference("hdmi:CARD=vc4hdmi0,DEV=0"))
        assertNull(ShairportSyncService.cardReference("default"))
    }

    @Test
    fun `a bad HDMI range falls back and keeps the gap`() {
        val bad = context(ServiceSettings(shairportOptions = "cec_volume=yes;cec_volume_min=50;cec_volume_max=10"))
        assertEquals(ShairportSyncOptions.CecVolume(true, 9, 10), ShairportSyncOptions.cecVolume(bad))
        assertEquals(ShairportSyncOptions.CecVolume(false, 1, 40), ShairportSyncOptions.cecVolume(context(ServiceSettings())))
        val wakes = context(ServiceSettings(shairportOptions = "cec_volume=yes;cec_tv_wakes=yes"))
        assertEquals(false, ShairportSyncOptions.cecVolume(wakes).tvOff)
        val timed = context(ServiceSettings(
            shairportOptions = "cec_volume=yes;cec_tv_wait=30;cec_off_delay=5;cec_grace=999;cec_keep_connected=yes"))
        val custom = ShairportSyncOptions.cecVolume(timed)
        assertEquals(listOf(30, 5, 15), listOf(custom.tvWait, custom.offDelay, custom.grace))
        assertEquals(false, custom.disconnect)
    }
}
