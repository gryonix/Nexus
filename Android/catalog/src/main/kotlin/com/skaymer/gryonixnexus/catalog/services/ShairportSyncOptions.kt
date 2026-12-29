package com.skaymer.gryonixnexus.catalog.services

import com.skaymer.gryonixnexus.catalog.ServiceContext

/** The speaker's extra settings, as shairport-sync.conf */
object ShairportSyncOptions {
    /** How one option's value is checked and written */
    sealed class Kind {
        data class Choice(val allowed: List<String>) : Kind()
        data class Number(val low: Double, val high: Double) : Kind()
        data object Control : Kind()
    }

    data class Option(val section: String, val key: String, val kind: Kind)

    /** Every option the app may set, in file order */
    val options: List<Option> = listOf(
        Option("general", "interpolation", Kind.Choice(listOf("auto", "basic", "soxr"))),
        Option("general", "volume_range_db", Kind.Number(30.0, 100.0)),
        Option("general", "volume_max_db", Kind.Number(-96.0, 24.0)),
        Option("general", "ignore_volume_control", Kind.Choice(listOf("yes", "no"))),
        Option("general", "default_airplay_volume", Kind.Number(-30.0, 0.0)),
        Option("general", "audio_backend_latency_offset_in_seconds", Kind.Number(-1.0, 1.0)),
        Option("general", "audio_backend_buffer_desired_length_in_seconds", Kind.Number(0.01, 1.5)),
        Option("general", "drift_tolerance_in_seconds", Kind.Number(0.001, 0.02)),
        Option("general", "allow_session_interruption", Kind.Choice(listOf("yes", "no"))),
        Option("general", "session_timeout", Kind.Number(20.0, 3600.0)),
        Option("alsa", "mixer_control_name", Kind.Control),
        Option("alsa", "output_rate", Kind.Choice(listOf("auto", "44100", "88200", "176400", "352800"))),
        Option("alsa", "output_format", Kind.Choice(listOf("auto", "S16", "S16_LE", "S24", "S24_3LE", "S32"))),
        Option("alsa", "disable_standby_mode", Kind.Choice(listOf("never", "auto", "always"))),
        Option("alsa", "disable_synchronization", Kind.Choice(listOf("yes", "no"))),
        Option("cec", "cec_volume", Kind.Choice(listOf("yes", "no"))),
        Option("cec", "cec_volume_min", Kind.Number(0.0, 100.0)),
        Option("cec", "cec_volume_max", Kind.Number(1.0, 100.0)),
        Option("cec", "cec_tv_wakes", Kind.Choice(listOf("yes", "no"))),
        Option("cec", "cec_tv_wait", Kind.Number(10.0, 180.0)),
        Option("cec", "cec_keep_connected", Kind.Choice(listOf("yes", "no"))),
        Option("cec", "cec_off_delay", Kind.Number(1.0, 60.0)),
        Option("cec", "cec_grace", Kind.Number(5.0, 120.0)),
        Option("power", "power_on_connect", Kind.Choice(listOf("yes", "no"))),
        Option("power", "power_off_disconnect", Kind.Choice(listOf("yes", "no"))),
        Option("power", "power_off_delay", Kind.Number(30.0, 1800.0)),
    )

    /** The speaker's own volume, moved over HDMI */
    data class CecVolume(val enabled: Boolean, val lowest: Int, val highest: Int, val tvOff: Boolean = true,
        val tvWait: Int = 60, val disconnect: Boolean = true, val offDelay: Int = 2, val grace: Int = 15)

    const val CEC_PIPE_DIRECTORY = "/run/shairport-sync"
    const val CEC_DEFAULT_LOWEST = 1
    const val CEC_DEFAULT_HIGHEST = 40

    /** HDMI volume settings, defaults where missing or bad */
    fun cecVolume(context: ServiceContext): CecVolume {
        val given = parsed(context.settings.shairportOptions)
        fun number(key: String, fallback: Int): Int {
            val text = given.lastOrNull { it.first == key }?.second ?: return fallback
            val kind = options.first { it.key == key }.kind
            return if (rendered(kind, text) != null) text.toIntOrNull() ?: fallback else fallback
        }
        val lowest = number("cec_volume_min", CEC_DEFAULT_LOWEST)
        val highest = number("cec_volume_max", CEC_DEFAULT_HIGHEST)
        return CecVolume(
            enabled = given.lastOrNull { it.first == "cec_volume" }?.second == "yes",
            lowest = minOf(lowest, highest - 1),
            highest = highest,
            tvOff = given.lastOrNull { it.first == "cec_tv_wakes" }?.second != "yes",
            tvWait = number("cec_tv_wait", 60),
            disconnect = given.lastOrNull { it.first == "cec_keep_connected" }?.second != "yes",
            offDelay = number("cec_off_delay", 2),
            grace = number("cec_grace", 15),
        )
    }

    /** Power settings of the speaker */
    data class SpeakerPower(val onConnect: Boolean, val offDisconnect: Boolean, val offDelay: Int)

    const val POWER_DIRECTORY = "/run/gryonixnexus/speaker-power"
    const val POWER_MOUNT = "/run/speaker-power"
    const val POWER_DEFAULT_DELAY = 120

    /** Speaker power settings; waking defaults on with HDMI volume */
    fun speakerPower(context: ServiceContext): SpeakerPower =
        speakerPower(context.settings.shairportOptions, ShairportSyncService.cecActive(context))

    /** Power settings from an options string */
    fun speakerPower(options: String, onDefault: Boolean): SpeakerPower {
        val given = parsed(options)
        fun find(key: String) = given.lastOrNull { it.first == key }?.second
        val onConnect = when (find("power_on_connect")) {
            "yes" -> true
            "no" -> false
            else -> onDefault
        }
        val delay = find("power_off_delay")?.takeIf { rendered(Kind.Number(30.0, 1800.0), it) != null }?.toIntOrNull()
        return SpeakerPower(onConnect, find("power_off_disconnect") == "yes", delay ?: POWER_DEFAULT_DELAY)
    }

    /** Whether the player reports its sessions to the power service */
    fun powerActive(context: ServiceContext): Boolean = speakerPower(context).let { it.onConnect || it.offDisconnect }

    /** The player's session hooks, written into the config */
    private val SESSION_BLOCK: String
        get() {
            val file = "$POWER_MOUNT/airplay"
            return "sessioncontrol = {\n  run_this_before_entering_active_state = \"/bin/sh -c 'echo on > $file'\";\n" +
                "  run_this_after_exiting_active_state = \"/bin/sh -c 'echo off > $file'\";\n" +
                "  active_state_timeout = 10.0;\n};\n"
        }

    /** The options string as key and value pairs */
    fun parsed(text: String): List<Pair<String, String>> =
        text.split(';').filter { it.isNotEmpty() }.mapNotNull { pair ->
            val equals = pair.indexOf('=')
            if (equals < 0) null else pair.substring(0, equals).trim() to pair.substring(equals + 1).trim()
        }

    /** Pairs back into the stored string */
    fun text(values: Map<String, String>): String =
        options.mapNotNull { option -> values[option.key]?.takeIf { it.isNotEmpty() }?.let { "${option.key}=$it" } }
            .joinToString(";")

    /** The written form of a valid value, or null */
    fun rendered(kind: Kind, value: String): String? = when (kind) {
        is Kind.Choice -> if (value !in kind.allowed) null
            else if (value.all { it in '0'..'9' }) value else "\"$value\""
        is Kind.Number -> {
            val parts = value.removePrefix("-").split('.', limit = 2)
            val plain = parts.all { part -> part.isNotEmpty() && part.all { it in '0'..'9' } }
            val number = value.toDoubleOrNull()
            if (plain && number != null && number >= kind.low && number <= kind.high) value else null
        }
        Kind.Control -> {
            val fine = value.isNotEmpty() && value.length <= 40 &&
                value.all { it in 'a'..'z' || it in 'A'..'Z' || it in '0'..'9' || it in " _-" }
            if (fine) "\"$value\"" else null
        }
    }

    /** A short ALSA buffer keeps plughw cards in sync */
    private const val PLUG_BUFFER = "  buffer_size = 9600;\n  period_size = 1200;\n"

    /** Shortest buffer a plughw output stays filled with */
    const val PLUG_MINIMAL_BUFFER = 0.1
    private const val BUFFER_KEY = "audio_backend_buffer_desired_length_in_seconds"

    /** Where the output's volume is set */
    private class VolumeSetup(val plug: Boolean, val hardware: Boolean, val cec: Boolean)

    /** The value after output limits; null drops the line */
    private fun limited(key: String, value: String, setup: VolumeSetup): String? {
        val number = value.toDoubleOrNull() ?: 0.0
        if (key == BUFFER_KEY && setup.plug && number < PLUG_MINIMAL_BUFFER) return "0.1"
        if (key == "volume_max_db" && !setup.cec && number > 0) return if (setup.hardware) null else "0"
        return value
    }

    /** The volume control the user chose, if it is valid */
    fun mixerControl(context: ServiceContext): String {
        val chosen = parsed(context.settings.shairportOptions).lastOrNull { it.first == "mixer_control_name" }?.second
        return chosen?.takeIf { rendered(Kind.Control, it) != null }.orEmpty()
    }

    fun configContents(context: ServiceContext): String {
        val given = parsed(context.settings.shairportOptions)
        val cec = ShairportSyncService.cecActive(context)
        val plug = ShairportSyncService.outputDevice(context).startsWith("plughw:")
        val setup = VolumeSetup(plug, mixerControl(context).isNotEmpty(), cec)
        val out = StringBuilder()
        for (section in listOf("general", "alsa")) {
            out.append("$section = {\n")
            if (plug && section == "alsa") out.append(PLUG_BUFFER)
            for (option in options.filter { it.section == section }) {
                val value = if (cec && option.key == "ignore_volume_control") "yes"
                    else given.lastOrNull { it.first == option.key }?.second ?: continue
                if (rendered(option.kind, value) == null) continue
                val line = limited(option.key, value, setup)?.let { rendered(option.kind, it) } ?: continue
                out.append("  ${option.key} = $line;\n")
            }
            out.append("};\n")
        }
        if (cec) out.append(METADATA_BLOCK)
        if (powerActive(context)) out.append(SESSION_BLOCK)
        return out.toString()
    }

    private const val METADATA_BLOCK = "metadata = {\n  enabled = \"yes\";\n  include_cover_art = \"no\";\n" +
        "  pipe_name = \"$CEC_PIPE_DIRECTORY/metadata\";\n  pipe_timeout = 5000;\n};\n"
}
