package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.GryonixApplication
import com.skaymer.gryonixnexus.app.ui.design.BarIconButton
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSFullSheet
import com.skaymer.gryonixnexus.app.ui.design.MenuCheckItem
import com.skaymer.gryonixnexus.app.ui.design.MenuValueRow

/** The bell in the servers bar, with the unseen count */
@Composable
fun EventsBell(onClick: () -> Unit) {
    val log = (LocalContext.current.applicationContext as GryonixApplication).events
    val events by log.events.collectAsState()
    val seen by log.seenUpTo.collectAsState()
    val unseen = log.unseenCount(events, seen)
    BarIconButton(onClick = onClick) {
        Box {
            Icon(Icons.Outlined.Notifications, contentDescription = stringResource(R.string.events_title))
            if (unseen > 0) UnseenBadge(unseen, Modifier.align(Alignment.TopEnd).offset(x = 8.dp, y = (-6).dp))
        }
    }
}

@Composable
private fun UnseenBadge(count: Int, modifier: Modifier) {
    Text(
        if (count > 99) "99+" else count.toString(),
        color = Color.White,
        fontSize = 10.sp,
        fontWeight = FontWeight.Bold,
        textAlign = TextAlign.Center,
        modifier = modifier.background(Gryonix.colors.danger, CircleShape).widthIn(min = 16.dp).padding(horizontal = 4.dp),
    )
}

/** Everything that happened to the servers, newest first */
@Composable
fun FleetEventsSheet(onOpen: (String) -> Unit, onClose: () -> Unit) {
    IOSFullSheet(title = stringResource(R.string.events_title), onClose = onClose,
        closeLabel = stringResource(R.string.actions_done)) {
        FleetEventsList(onOpen)
    }
}

/** Events as their own section on the bar */
@Composable
fun EventsSection(onOpen: (String) -> Unit) {
    FleetEventsList(onOpen)
}

@Composable
private fun FleetEventsList(onOpen: (String) -> Unit) {
    val log = (LocalContext.current.applicationContext as GryonixApplication).events
    val events by log.events.collectAsState()
    var server by remember { mutableStateOf<String?>(null) }
    DisposableEffect(Unit) {
        log.markSeen()
        onDispose { log.markSeen() }
    }
    val servers = remember(events) { events.map { it.server }.filter { it.isNotEmpty() }.distinct().sorted() }
    val shown = remember(events, server) { server?.let { name -> events.filter { it.server == name } } ?: events }
    if (shown.isEmpty()) {
        AllQuiet()
        return
    }
    LazyColumn(Modifier.fillMaxSize(), contentPadding = GroupedContentPadding, verticalArrangement = GroupedSpacing) {
        if (servers.size > 1) item { ServerFilter(servers, server) { server = it } }
        item {
            GroupedSection {
                shown.forEachIndexed { index, event ->
                    FleetEventRow(event, showDivider = index < shown.lastIndex) { event.serverID?.let(onOpen) }
                }
            }
        }
    }
}

@Composable
private fun ServerFilter(servers: List<String>, chosen: String?, onChoose: (String?) -> Unit) {
    val all = stringResource(R.string.events_all_servers)
    GroupedSection {
        MenuValueRow(stringResource(R.string.events_server), chosen ?: all, showDivider = false) { close ->
            MenuCheckItem(all, chosen == null) { onChoose(null); close() }
            servers.forEach { name -> MenuCheckItem(name, chosen == name) { onChoose(name); close() } }
        }
    }
}

@Composable
private fun AllQuiet() {
    androidx.compose.foundation.layout.Column(
        Modifier.fillMaxSize().padding(32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = androidx.compose.foundation.layout.Arrangement.Center,
    ) {
        Icon(Icons.Outlined.Notifications, null, tint = Gryonix.colors.secondaryLabel, modifier = Modifier.size(44.dp))
        Text(stringResource(R.string.events_all_quiet), style = MaterialTheme.typography.titleMedium,
            modifier = Modifier.padding(top = 12.dp))
        Text(stringResource(R.string.events_all_quiet_note), color = Gryonix.colors.secondaryLabel,
            textAlign = TextAlign.Center, modifier = Modifier.padding(top = 6.dp))
    }
}
