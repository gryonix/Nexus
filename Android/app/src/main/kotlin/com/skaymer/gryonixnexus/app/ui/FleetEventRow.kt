package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material.icons.outlined.CheckCircle
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.events.FleetEvent
import com.skaymer.gryonixnexus.app.events.FleetEvent.Kind
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.servercontrol.ServerProblem
import java.text.DateFormat
import java.util.Date

/** One line of the events list */
@Composable
fun FleetEventRow(event: FleetEvent, showDivider: Boolean, onClick: () -> Unit) {
    GroupedRow(
        onClick = onClick,
        showDivider = showDivider,
        leading = { Icon(symbol(event), null, tint = tint(event), modifier = Modifier.size(22.dp)) },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(headline(event), style = MaterialTheme.typography.bodyLarge)
            detail(event)?.let {
                Text(it, style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.secondaryLabel, maxLines = 3)
            }
            Text(footnote(event), style = MaterialTheme.typography.labelSmall, color = Gryonix.colors.secondaryLabel)
        }
    }
}

@Composable
private fun headline(event: FleetEvent): String = when (event.kind) {
    Kind.PROBLEM_STARTED -> event.serverProblem?.let { stringResource(started(it)) }.orEmpty()
    Kind.PROBLEM_CLEARED -> event.serverProblem?.let { stringResource(cleared(it)) }.orEmpty()
    else -> event.title.orEmpty()
}

@Composable
private fun detail(event: FleetEvent): String? = when (event.kind) {
    Kind.OPERATION_SUCCEEDED -> stringResource(R.string.events_finished)
    Kind.OPERATION_FAILED -> event.detail ?: stringResource(R.string.events_failed)
    else -> event.detail
}

private fun footnote(event: FleetEvent): String {
    val time = DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT).format(Date(event.date))
    return if (event.server.isEmpty()) time else "${event.server} · $time"
}

private fun symbol(event: FleetEvent): ImageVector = when (event.kind) {
    Kind.PROBLEM_STARTED -> Icons.Filled.Warning
    Kind.PROBLEM_CLEARED -> Icons.Filled.CheckCircle
    Kind.OPERATION_SUCCEEDED -> Icons.Outlined.CheckCircle
    Kind.OPERATION_FAILED -> Icons.Filled.Cancel
    Kind.NOTIFICATION -> Icons.Filled.Notifications
}

@Composable
private fun tint(event: FleetEvent): Color = when (event.kind) {
    Kind.PROBLEM_STARTED ->
        if (event.serverProblem == ServerProblem.UPDATES_PENDING) Gryonix.colors.accent else Gryonix.colors.warning
    Kind.PROBLEM_CLEARED, Kind.OPERATION_SUCCEEDED -> Gryonix.colors.success
    Kind.OPERATION_FAILED -> Gryonix.colors.danger
    Kind.NOTIFICATION -> Gryonix.colors.accent
}

private fun started(problem: ServerProblem): Int = when (problem) {
    ServerProblem.UNREACHABLE -> R.string.events_unreachable
    ServerProblem.DISK_ALMOST_FULL -> R.string.events_disk_full
    ServerProblem.SERVICE_DOWN -> R.string.events_service_down
    ServerProblem.UPDATES_PENDING -> R.string.events_updates_waiting
}

private fun cleared(problem: ServerProblem): Int = when (problem) {
    ServerProblem.UNREACHABLE -> R.string.events_reachable
    ServerProblem.DISK_ALMOST_FULL -> R.string.events_disk_ok
    ServerProblem.SERVICE_DOWN -> R.string.events_services_up
    ServerProblem.UPDATES_PENDING -> R.string.events_updates_done
}
