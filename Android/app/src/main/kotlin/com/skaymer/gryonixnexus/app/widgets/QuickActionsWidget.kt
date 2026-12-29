package com.skaymer.gryonixnexus.app.widgets

import android.content.ComponentName
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceModifier
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.RowScope
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.MainActivity
import com.skaymer.gryonixnexus.app.shell.AppTab

/** Shortcuts into the app, with the fleet's one-line state */
class QuickActionsWidget : SnapshotWidget() {
    override val sizeMode = SizeMode.Responsive(setOf(ServerLoadWidget.SMALL, ServerLoadWidget.MEDIUM))

    @Composable
    override fun Content(snapshot: FleetSnapshot?) {
        val context = LocalContext.current
        val wide = LocalSize.current.width >= ServerLoadWidget.MEDIUM.width
        val actions = listOf(
            AppTab.SERVERS to R.string.widget_action_servers,
            AppTab.METRICS to R.string.widget_action_metrics,
            AppTab.VPN to R.string.widget_action_vpn,
            AppTab.CONFIGURATOR to R.string.widget_action_configurator,
        )
        WidgetFrame {
            Column(GlanceModifier.fillMaxSize()) {
                if (wide) {
                    WidgetHeader(line(context, snapshot), snapshot?.let(WidgetPresentation::fleet))
                    Spacer(GlanceModifier.height(8.dp))
                    Row(GlanceModifier.fillMaxWidth().defaultWeight()) {
                        actions.forEach { (tab, title) -> ActionTile(tab, context.getString(title)) }
                    }
                } else {
                    Row(GlanceModifier.fillMaxWidth().defaultWeight()) {
                        actions.take(2).forEach { (tab, title) -> ActionTile(tab, context.getString(title)) }
                    }
                    Spacer(GlanceModifier.height(6.dp))
                    Row(GlanceModifier.fillMaxWidth().defaultWeight()) {
                        actions.drop(2).forEach { (tab, title) -> ActionTile(tab, context.getString(title)) }
                    }
                }
            }
        }
    }

    private fun line(context: android.content.Context, snapshot: FleetSnapshot?): String {
        val attention = snapshot?.servicesNeedingAttention ?: 0
        return when {
            snapshot == null || snapshot.servers.isEmpty() -> "gryonixNexus"
            attention > 0 -> context.getString(R.string.widget_need_attention, attention)
            else -> context.getString(R.string.widget_all_well)
        }
    }
}

/** One rounded tile that opens a section */
@Composable
private fun RowScope.ActionTile(tab: AppTab, title: String) {
    val context = LocalContext.current
    val intent = ShortcutTarget.intent(ShortcutTarget.Tab(tab))
        .setComponent(ComponentName(context, MainActivity::class.java))
    Box(GlanceModifier.defaultWeight().fillMaxSize().padding(end = 6.dp)) {
        Box(
            GlanceModifier.fillMaxSize().cornerRadius(14.dp)
                .background(if (LocalWidgetLook.current.isDark) Color(0x1FFFFFFF) else Color(0x80FFFFFF))
                .clickable(actionStartActivity(intent)),
            contentAlignment = Alignment.Center,
        ) {
            WidgetText(title, size = 12.sp, weight = FontWeight.Medium, color = LocalWidgetLook.current.accent)
        }
    }
}
