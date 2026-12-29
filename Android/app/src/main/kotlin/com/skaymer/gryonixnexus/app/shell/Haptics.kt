package com.skaymer.gryonixnexus.app.shell

import android.os.Build
import android.view.HapticFeedbackConstants

object Haptics {
    /** The same key the other app writes */
    const val KEY = "haptics.enabled"

    const val LEVEL_KEY = "haptics.level"

    fun isEnabled(stored: Boolean?): Boolean = stored ?: true

    /** How much the app vibrates */
    enum class Level(val raw: String) {
        ALL("all"), IMPORTANT("important"), OFF("off");

        companion object {
            fun of(raw: String?, enabled: Boolean?): Level =
                entries.firstOrNull { it.raw == raw } ?: if (isEnabled(enabled)) ALL else OFF
        }
    }

    fun allows(level: Level, feel: Feel): Boolean = when (level) {
        Level.ALL -> true
        Level.IMPORTANT -> feel.isImportant
        Level.OFF -> false
    }

    /** What a moment feels like */
    enum class Feel {
        /** An ordinary button */
        TAP,

        /** A button that destroys something */
        WEIGHTY,

        SUCCESS,
        FAILURE,

        /** A choice changed: a check, a wheel line, a page */
        SELECTION;

        val isImportant: Boolean get() = this == WEIGHTY || this == SUCCESS || this == FAILURE
    }

    fun constant(feel: Feel, sdk: Int = Build.VERSION.SDK_INT): Int = when (feel) {
        Feel.TAP -> HapticFeedbackConstants.VIRTUAL_KEY
        Feel.SELECTION -> HapticFeedbackConstants.CLOCK_TICK
        Feel.WEIGHTY -> HapticFeedbackConstants.LONG_PRESS
        Feel.SUCCESS ->
            if (sdk >= Build.VERSION_CODES.R) HapticFeedbackConstants.CONFIRM
            else HapticFeedbackConstants.VIRTUAL_KEY
        Feel.FAILURE ->
            if (sdk >= Build.VERSION_CODES.R) HapticFeedbackConstants.REJECT
            else HapticFeedbackConstants.LONG_PRESS
    }
}

/** Whether the device answers a press */
fun SettingsStore.hapticsEnabled(): Boolean = hapticsLevel() != Haptics.Level.OFF

fun SettingsStore.setHapticsEnabled(value: Boolean) =
    setHapticsLevel(if (value) Haptics.Level.ALL else Haptics.Level.OFF)

fun SettingsStore.hapticsLevel(): Haptics.Level =
    Haptics.Level.of(string(Haptics.LEVEL_KEY), boolean(Haptics.KEY))

fun SettingsStore.setHapticsLevel(level: Haptics.Level) {
    setString(Haptics.LEVEL_KEY, level.raw)
    setBoolean(Haptics.KEY, level != Haptics.Level.OFF)
}
