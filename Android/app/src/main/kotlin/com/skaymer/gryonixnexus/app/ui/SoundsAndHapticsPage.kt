package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.shell.SettingsStore
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow

/** Vibration and every sound the app makes, in one place */
@Composable
internal fun SoundsAndHapticsPage(store: SettingsStore) {
    val revision by store.revision.collectAsState()
    LazyColumn(
        Modifier.fillMaxSize().background(Gryonix.colors.groupedBackground),
        contentPadding = GroupedContentPadding,
        verticalArrangement = GroupedSpacing,
    ) {
        item {
            GroupedSection(footer = stringResource(R.string.haptics_level_note)) {
                HapticsLevelRow(store, revision)
            }
        }
        item { NotifySoundsSection(store) }
        item {
            GroupedSection(footer = stringResource(R.string.sounds_operation_finished_note)) {
                val on = remember(revision) { store.boolean(OPERATION_SOUND_KEY) ?: false }
                ToggleRow(
                    title = stringResource(R.string.sounds_operation_finished),
                    checked = on,
                    onCheckedChange = { store.setBoolean(OPERATION_SOUND_KEY, it) },
                    showDivider = false,
                )
            }
        }
    }
}

/** The same key the other app writes */
const val OPERATION_SOUND_KEY = "sounds.operationFinished"
