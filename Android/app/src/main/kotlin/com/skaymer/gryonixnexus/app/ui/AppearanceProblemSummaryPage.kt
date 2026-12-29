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
import com.skaymer.gryonixnexus.app.ui.design.MenuCheckItem
import com.skaymer.gryonixnexus.app.ui.design.MenuValueRow
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.servercontrol.ServerProblem

/** Appearance → Problem summary: the tiles above the servers */
@Composable
internal fun AppearanceProblemSummaryPage(store: SettingsStore) {
    val revision by store.revision.collectAsState()
    val mode = remember(revision) { storedProblemSummaryMode(store) }
    val hiddenRaw = remember(revision) { store.string(PROBLEM_SUMMARY_HIDDEN_KEY) }
    val tiles = remember(hiddenRaw) { visibleProblemTiles(hiddenRaw) }
    LazyColumn(
        Modifier.fillMaxSize().background(Gryonix.colors.groupedBackground),
        contentPadding = GroupedContentPadding,
        verticalArrangement = GroupedSpacing,
    ) {
        item {
            GroupedSection(footer = stringResource(R.string.problem_summary_footer)) {
                MenuValueRow(stringResource(R.string.problem_summary_show), stringResource(modeTitle(mode)),
                    showDivider = false) { close ->
                    ProblemSummaryMode.entries.forEach { option ->
                        MenuCheckItem(stringResource(modeTitle(option)), option == mode) {
                            store.setString(PROBLEM_SUMMARY_MODE_KEY, option.raw)
                            close()
                        }
                    }
                }
            }
        }
        if (mode != ProblemSummaryMode.NEVER) {
            item {
                GroupedSection(header = stringResource(R.string.problem_summary_tiles)) {
                    ServerProblem.entries.forEach { problem ->
                        ToggleRow(
                            title = stringResource(title(problem)),
                            checked = problem in tiles,
                            onCheckedChange = {
                                store.setString(PROBLEM_SUMMARY_HIDDEN_KEY, problemTilesHiddenRaw(hiddenRaw, problem, it))
                            },
                            showDivider = problem != ServerProblem.entries.last(),
                        )
                    }
                }
            }
        }
    }
}

/** The value shown on the Appearance row */
@Composable
internal fun problemSummaryValue(store: SettingsStore, revision: Long): String {
    val mode = remember(revision) { storedProblemSummaryMode(store) }
    if (mode == ProblemSummaryMode.NEVER) return stringResource(R.string.widget_off)
    val count = remember(revision) { visibleProblemTiles(store.string(PROBLEM_SUMMARY_HIDDEN_KEY)).size }
    return "$count/${ServerProblem.entries.size}"
}

/** The words for one mode */
private fun modeTitle(mode: ProblemSummaryMode): Int = when (mode) {
    ProblemSummaryMode.ALWAYS -> R.string.settings_group_always
    ProblemSummaryMode.PROBLEMS -> R.string.problem_summary_when_problem
    ProblemSummaryMode.NEVER -> R.string.settings_group_never
}
