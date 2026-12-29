package com.skaymer.gryonixnexus.app.ui.design

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import com.skaymer.gryonixnexus.servercontrol.HealthLevel

/** One colour per state, shared by every screen */
@Composable
fun HealthLevel.color(): Color = when (this) {
    HealthLevel.OK -> Gryonix.colors.success
    HealthLevel.WARNING -> Gryonix.colors.warning
    HealthLevel.CRITICAL -> Gryonix.colors.danger
    HealthLevel.UNKNOWN -> Gryonix.colors.tertiaryLabel
}
