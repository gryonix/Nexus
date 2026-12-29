package com.skaymer.gryonixnexus.app.widgets

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceModifier
import androidx.glance.GlanceTheme
import androidx.glance.LocalContext
import androidx.glance.action.clickable
import androidx.glance.action.actionStartActivity
import androidx.glance.appwidget.LinearProgressIndicator
import androidx.glance.ImageProvider
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.skaymer.gryonixnexus.R
import androidx.glance.appwidget.AndroidRemoteViews
import android.widget.RemoteViews
import com.skaymer.gryonixnexus.app.MainActivity

/** The rounded card; a tap opens the app */
@Composable
fun WidgetFrame(content: @Composable () -> Unit) {
    Box(
        GlanceModifier.fillMaxSize().cornerRadius(22.dp).background(widgetBackground(LocalWidgetLook.current))
            .padding(14.dp).clickable(actionStartActivity<MainActivity>()),
    ) { content() }
}

@Composable
fun WidgetText(
    text: String,
    size: TextUnit = 12.sp,
    weight: FontWeight = FontWeight.Normal,
    color: Color? = null,
    secondary: Boolean = false,
    maxLines: Int = 1,
) {
    val provider = color?.let { ColorProvider(it) } ?: widgetInk(secondary)
    Text(text, style = TextStyle(fontSize = size, fontWeight = weight, color = provider), maxLines = maxLines)
}

/** Verdict dot, title, headline, detail and age */
@Composable
fun StatusCard(verdict: WidgetPresentation.Verdict, title: String, headline: String, detail: String?, age: String?) {
    WidgetFrame {
        Column(GlanceModifier.fillMaxSize()) {
            WidgetHeader(title, verdict)
            Spacer(GlanceModifier.defaultWeight())
            WidgetText(headline, size = 20.sp, weight = FontWeight.Bold, maxLines = 2)
            detail?.let {
                Spacer(GlanceModifier.height(4.dp))
                WidgetText(it, secondary = true, maxLines = 2)
            }
            if (LocalWidgetLook.current.showsUpdated) age?.let { WidgetText(it, size = 11.sp, secondary = true) }
        }
    }
}

/** What a widget says before the app read anything */
@Composable
fun UnavailableCard(title: String, available: Boolean, hint: Int = R.string.widget_open_server_once) {
    val context = LocalContext.current
    WidgetFrame {
        Column(GlanceModifier.fillMaxSize()) {
            WidgetText(title, secondary = true)
            Spacer(GlanceModifier.height(4.dp))
            WidgetText(context.getString(if (available) R.string.widget_nothing_read else R.string.widget_open_app), size = 13.sp)
            Spacer(GlanceModifier.height(2.dp))
            WidgetText(context.getString(hint), size = 11.sp, secondary = true, maxLines = 3)
        }
    }
}

/** A labelled share drawn as segments */
@Composable
fun LoadBar(name: String, percent: Double?) = MetricRow(name, percent)
