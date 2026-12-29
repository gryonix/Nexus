package com.skaymer.gryonixnexus.app.widgets

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceModifier
import androidx.glance.GlanceTheme
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.unit.ColorProvider
import com.skaymer.gryonixnexus.app.GryonixApplication
import com.skaymer.gryonixnexus.app.shell.AppAccent
import com.skaymer.gryonixnexus.app.shell.SettingsStore
import com.skaymer.gryonixnexus.app.shell.appAccent

/** How the widgets look, as chosen in the app */
data class WidgetLook(
    val background: Background = Background.TINTED,
    val accent: Color = Color(0xFF007AFF),
    val showsUpdated: Boolean = true,
    val showsMachine: Boolean = true,
) {
    enum class Background(val raw: String) {
        TINTED("tinted"), PLAIN("plain"), DARK("dark");

        companion object {
            fun of(raw: String?): Background = entries.firstOrNull { it.raw == raw } ?: TINTED
        }
    }

    val isDark: Boolean get() = background == Background.DARK

    companion object {
        const val BACKGROUND_KEY = "widgets.background"
        const val UPDATED_KEY = "widgets.showsUpdated"
        const val MACHINE_KEY = "widgets.showsMachine"

        fun read(context: Context): WidgetLook {
            val store = (context.applicationContext as? GryonixApplication)?.store ?: return WidgetLook()
            return of(store)
        }

        fun of(store: SettingsStore): WidgetLook = WidgetLook(
            background = Background.of(store.string(BACKGROUND_KEY)),
            accent = accentColour(store.appAccent()),
            showsUpdated = store.boolean(UPDATED_KEY) ?: true,
            showsMachine = store.boolean(MACHINE_KEY) ?: true,
        )

        /** The light variant of each accent */
        fun accentColour(accent: AppAccent): Color = Color(
            when (accent) {
                AppAccent.APP -> 0xFF007AFF
                AppAccent.RED -> 0xFFFF3B30
                AppAccent.ORANGE -> 0xFFFF9500
                AppAccent.YELLOW -> 0xFFFFCC00
                AppAccent.GREEN -> 0xFF34C759
                AppAccent.TEAL -> 0xFF30B0C7
                AppAccent.PURPLE -> 0xFFAF52DE
                AppAccent.PINK -> 0xFFFF2D55
                AppAccent.GRAPHITE -> 0xFF8E8E93
                AppAccent.BLACK -> 0xFF3A3A3C
                AppAccent.INDIGO -> 0xFF5856D6
                AppAccent.BROWN -> 0xFFA2845E
            },
        )
    }
}

val LocalWidgetLook = compositionLocalOf { WidgetLook() }

/** The card's background for the chosen look */
@Composable
fun widgetBackground(look: WidgetLook): ColorProvider = when (look.background) {
    WidgetLook.Background.TINTED -> ColorProvider(
        day = lerp(Color.White, look.accent, 0.20f),
        night = lerp(Color(0xFF1C1C1E), look.accent, 0.28f),
    )
    WidgetLook.Background.PLAIN -> GlanceTheme.colors.widgetBackground
    WidgetLook.Background.DARK -> ColorProvider(lerp(Color(0xFF12141C), look.accent, 0.18f))
}

/** Main text colour for the look */
@Composable
fun widgetInk(secondary: Boolean): ColorProvider {
    val look = LocalWidgetLook.current
    return when {
        look.isDark -> ColorProvider(if (secondary) Color(0xB3FFFFFF) else Color.White)
        secondary -> GlanceTheme.colors.onSurfaceVariant
        else -> GlanceTheme.colors.onSurface
    }
}

/** A row of short bars, filled to the share */
@Composable
fun SegmentBar(percent: Double?, segments: Int = 10) {
    val filled = Math.round((percent ?: 0.0) / 100 * segments).toInt()
    val on = WidgetPresentation.loadTint(percent) ?: Color(0xFF8E8E93)
    val off = if (LocalWidgetLook.current.isDark) Color(0x33FFFFFF) else Color(0x22000000)
    Row(GlanceModifier.fillMaxWidth()) {
        repeat(segments.coerceAtMost(10)) { index ->
            Box(GlanceModifier.defaultWeight().padding(end = 2.dp)) {
                Box(
                    GlanceModifier.fillMaxWidth().height(4.dp).cornerRadius(2.dp)
                        .background(if (index < filled) on else off),
                ) {}
            }
        }
    }
}

/** Name, number and segmented bar */
@Composable
fun MetricRow(name: String, percent: Double?) {
    Column(GlanceModifier.fillMaxWidth()) {
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            WidgetText(name, size = 11.sp, weight = FontWeight.Medium)
            Spacer(GlanceModifier.defaultWeight())
            WidgetText(WidgetPresentation.percent(percent), size = 12.sp, weight = FontWeight.Bold)
        }
        Spacer(GlanceModifier.height(3.dp))
        SegmentBar(percent)
    }
}

/** An accent square, the title, and the verdict's dot */
@Composable
fun WidgetHeader(title: String, verdict: WidgetPresentation.Verdict?) {
    Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Box(GlanceModifier.size(16.dp).cornerRadius(5.dp).background(LocalWidgetLook.current.accent)) {}
        Spacer(GlanceModifier.width(6.dp))
        Box(GlanceModifier.defaultWeight()) { WidgetText(title, size = 14.sp, weight = FontWeight.Bold) }
        verdict?.let { WidgetText("●", size = 11.sp, color = WidgetPresentation.tint(it)) }
    }
}
