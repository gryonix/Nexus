// Small card bodies: four readings on one grid, the network beside.

package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.servers.MetricsFormat
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.servercontrol.HostMetricsSnapshot
import com.skaymer.gryonixnexus.servercontrol.MetricsIndicatorStyle
import kotlin.math.roundToInt

/** One reading: its short name and how full it is */
internal data class SmallReading(val label: String, val fraction: Double?)

@Composable
internal fun smallReadings(snapshot: HostMetricsSnapshot?): List<SmallReading> = listOf(
    SmallReading(stringResource(R.string.metrics_short_cpu), snapshot?.cpuPercent?.div(100)),
    SmallReading(stringResource(R.string.metrics_short_mem), snapshot?.memUsedFraction),
    SmallReading(stringResource(R.string.metrics_short_disk), snapshot?.diskUsedFraction),
    SmallReading(stringResource(R.string.metrics_short_swap), snapshot?.takeUnless { it.isPartial }?.swapUsedFraction),
)

/** The grid, with the network below or beside */
@Composable
internal fun SmallReadings(snapshot: HostMetricsSnapshot?, style: MetricsIndicatorStyle, wide: Boolean, netLine: Boolean) {
    if (wide) {
        Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            SmallMetricsGrid(snapshot, style, Modifier.weight(1f))
            Column(Modifier.width(64.dp), horizontalAlignment = Alignment.End) {
                FaceLabel(CompactNetText.up(snapshot), TextAlign.End)
                FaceLabel(CompactNetText.down(snapshot), TextAlign.End)
            }
        }
    } else {
        SmallMetricsGrid(snapshot, style)
        if (netLine) CompactNetLine(snapshot)
    }
}

/** Four columns of name, number and indicator, rows level */
@Composable
internal fun SmallMetricsGrid(snapshot: HostMetricsSnapshot?, style: MetricsIndicatorStyle, modifier: Modifier = Modifier) {
    Row(modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        smallReadings(snapshot).forEach { reading ->
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                FaceLabel(reading.label)
                FaceNumber(reading.fraction)
                SmallIndicator(reading.fraction, style)
            }
        }
    }
}

/** The network rates on one line */
@Composable
fun CompactNetLine(snapshot: HostMetricsSnapshot?) {
    FaceLabel("${CompactNetText.up(snapshot)}  ${CompactNetText.down(snapshot)}")
}

/** Sent and received rates as short text */
internal object CompactNetText {
    fun up(snapshot: HostMetricsSnapshot?): String = "↑ " + rate(snapshot?.netSentPerSecond)

    fun down(snapshot: HostMetricsSnapshot?): String = "↓ " + rate(snapshot?.netReceivedPerSecond)

    private fun rate(value: Double?): String = value?.let { MetricsFormat.bytes(it.toLong()) } ?: "—"
}

/** The colour a load is drawn in */
@Composable
internal fun loadTint(fraction: Double): Color = when {
    fraction < 0.6 -> Gryonix.colors.success
    fraction < 0.85 -> Color(0xFFFFCC00)
    fraction < 0.95 -> Gryonix.colors.warning
    else -> Gryonix.colors.danger
}

private val LABEL_SIZE: TextUnit = 11.sp
private val NUMBER_SIZE: TextUnit = 13.sp

@Composable
private fun FaceLabel(text: String, align: TextAlign = TextAlign.Start) {
    Text(text, fontSize = LABEL_SIZE, lineHeight = 13.sp, color = Gryonix.colors.secondaryLabel,
        maxLines = 1, softWrap = false, overflow = TextOverflow.Ellipsis, textAlign = align)
}

/** A reading's number, coloured once the load is high */
@Composable
private fun FaceNumber(fraction: Double?) {
    val color = when {
        fraction == null -> Gryonix.colors.secondaryLabel
        fraction < 0.6 -> Gryonix.colors.label
        else -> loadTint(fraction)
    }
    Text(fraction?.let { "${(it * 100).roundToInt()}" } ?: "—", fontSize = NUMBER_SIZE, lineHeight = 16.sp,
        fontWeight = FontWeight.SemiBold, color = color, maxLines = 1, softWrap = false)
}

/** The load drawn small, in the app's chosen style */
@Composable
private fun SmallIndicator(fraction: Double?, style: MetricsIndicatorStyle) {
    when (style) {
        MetricsIndicatorStyle.BARS -> SegmentedBar(fraction ?: 0.0, 6)
        MetricsIndicatorStyle.TRACK -> ThinLoadBar(fraction)
        MetricsIndicatorStyle.RINGS -> MiniRing(fraction)
        MetricsIndicatorStyle.MINIMAL -> Unit
    }
}

/** A flat capsule filled to the load */
@Composable
private fun ThinLoadBar(fraction: Double?) {
    val shape = RoundedCornerShape(50)
    Box(Modifier.fillMaxWidth().height(3.dp).clip(shape).background(Gryonix.colors.label.copy(alpha = 0.1f))) {
        if (fraction != null) {
            Box(Modifier.fillMaxWidth(fraction.coerceIn(0.0, 1.0).toFloat()).fillMaxHeight().background(loadTint(fraction), shape))
        }
    }
}

/** A small ring filled to the load */
@Composable
private fun MiniRing(fraction: Double?) {
    val track = Gryonix.colors.label.copy(alpha = 0.1f)
    val tint = fraction?.let { loadTint(it) }
    Canvas(Modifier.size(17.dp)) {
        val stroke = 3.dp.toPx()
        val inset = stroke / 2
        val arc = androidx.compose.ui.geometry.Size(size.width - stroke, size.height - stroke)
        drawArc(track, 0f, 360f, false, Offset(inset, inset), arc, style = Stroke(stroke))
        if (fraction != null && tint != null) {
            drawArc(tint, -90f, 360f * fraction.coerceIn(0.0, 1.0).toFloat(), false, Offset(inset, inset), arc,
                style = Stroke(stroke, cap = StrokeCap.Round))
        }
    }
}
