package com.skaymer.gryonixnexus.app.ui

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.app.ui.design.WheelRow

private val DELAYS = listOf("30", "60", "120", "300", "600", "1800")
private const val STANDARD_DELAY = "120"

/** Whether a power switch is on; unset follows the standard */
private fun switchedOn(values: Map<String, String>, key: String, standard: Boolean): Boolean =
    when (values[key]) {
        "yes" -> true
        "no" -> false
        else -> standard
    }

/** Switching the speaker on and off with its players */
@Composable
internal fun SpeakerPowerSection(hdmi: Boolean, values: Map<String, String>, onChange: (Map<String, String>) -> Unit) {
    val footer = stringResource(if (hdmi) R.string.speaker_power_footer_hdmi else R.string.speaker_power_footer_other)
    GroupedSection(header = stringResource(R.string.speaker_section_power), footer = footer) {
        SpeakerPowerRows(hdmi, values, false, onChange)
    }
}

/** The power rows, for a section that holds more rows */
@Composable
internal fun SpeakerPowerRows(
    hdmi: Boolean,
    values: Map<String, String>,
    dividerAfter: Boolean,
    onChange: (Map<String, String>) -> Unit,
) {
    val on = switchedOn(values, "power_on_connect", hdmi && values["cec_volume"] == "yes")
    val off = switchedOn(values, "power_off_disconnect", false)
    ToggleRow(stringResource(R.string.speaker_power_on), on,
        { onChange(values + ("power_on_connect" to if (it) "yes" else "no")) },
        showDivider = true, infoNote = stringResource(R.string.speaker_info_power_on))
    ToggleRow(stringResource(R.string.speaker_power_off), off,
        { onChange(values + ("power_off_disconnect" to if (it) "yes" else "no")) },
        showDivider = off || dividerAfter, infoNote = stringResource(R.string.speaker_info_power_off))
    if (off) PowerDelayRow(values, dividerAfter, onChange)
}

@Composable
private fun PowerDelayRow(values: Map<String, String>, dividerAfter: Boolean, onChange: (Map<String, String>) -> Unit) {
    val stored = values["power_off_delay"].orEmpty()
    val chosen = if (stored in DELAYS) stored else STANDARD_DELAY
    val labels = DELAYS.map { if (it == "30") "30 s" else stringResource(R.string.speaker_power_minutes, it.toInt() / 60) }
    WheelRow(
        title = stringResource(R.string.speaker_power_after),
        choices = labels,
        selected = DELAYS.indexOf(chosen),
        onSelect = { index ->
            val value = DELAYS[index]
            onChange(values + ("power_off_delay" to if (value == STANDARD_DELAY) "" else value))
        },
        showDivider = dividerAfter,
        infoNote = stringResource(R.string.speaker_info_power_after),
    )
}
