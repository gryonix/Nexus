package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.notify.NotifyPreferences
import com.skaymer.gryonixnexus.app.shell.SettingsStore
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSSegmentedControl
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.app.widgets.WidgetLook
import com.skaymer.gryonixnexus.app.widgets.WidgetRefresh

/** The widgets' look and refresh */
@Composable
internal fun WidgetSettingsPage(store: SettingsStore) {
    val revision by store.revision.collectAsState()
    val look = remember(revision) { WidgetLook.of(store) }
    val wishes = remember(revision) { NotifyPreferences.load(store) }
    val context = LocalContext.current
    val refresh: () -> Unit = { WidgetRefresh.reload(context) }
    LazyColumn(
        Modifier.fillMaxSize().background(Gryonix.colors.groupedBackground),
        contentPadding = GroupedContentPadding,
        verticalArrangement = GroupedSpacing,
    ) {
        item { LookSection(store, look, refresh) }
        item { WidgetRefreshSection(wishes) { it.save(store) } }
        item {
            GroupedSection {
                ActionRow(stringResource(R.string.widgets_refresh_now), onClick = refresh, showDivider = false)
            }
        }
    }
}

@Composable
private fun LookSection(store: SettingsStore, look: WidgetLook, refresh: () -> Unit) {
    val titles = mapOf(
        WidgetLook.Background.TINTED to stringResource(R.string.widgets_background_tinted),
        WidgetLook.Background.PLAIN to stringResource(R.string.widgets_background_plain),
        WidgetLook.Background.DARK to stringResource(R.string.widgets_background_dark),
    )
    GroupedSection(header = stringResource(R.string.widgets_look), note = stringResource(R.string.widgets_look_note)) {
        GroupedRow {
            IOSSegmentedControl(
                segments = WidgetLook.Background.entries,
                selected = look.background,
                label = { titles.getValue(it) },
                onSelect = { store.setString(WidgetLook.BACKGROUND_KEY, it.raw); refresh() },
            )
        }
        ToggleRow(stringResource(R.string.widgets_show_updated), look.showsUpdated, {
            store.setBoolean(WidgetLook.UPDATED_KEY, it); refresh()
        })
        ToggleRow(stringResource(R.string.widgets_show_machine), look.showsMachine, {
            store.setBoolean(WidgetLook.MACHINE_KEY, it); refresh()
        }, showDivider = false)
    }
}
