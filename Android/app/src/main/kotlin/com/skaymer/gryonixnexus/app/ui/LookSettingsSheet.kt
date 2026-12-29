package com.skaymer.gryonixnexus.app.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.GridView
import androidx.compose.material.icons.outlined.ViewAgenda
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.shell.SettingsStore
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.IOSFullSheet

/** Which look settings a screen's menu opens */
enum class LookSettings { CARDS, CHARTS }

/** Look settings opened from a screen's menu */
@Composable
fun LookSettingsSheet(kind: LookSettings, store: SettingsStore, onClose: () -> Unit) {
    var page by remember { mutableStateOf<String?>(null) }
    BackHandler(enabled = page != null) { page = null }
    IOSFullSheet(
        title = stringResource(lookTitle(kind, page)),
        onClose = onClose,
        closeLabel = stringResource(R.string.actions_done),
    ) {
        when (page) {
            LOOK_SUMMARY -> AppearanceProblemSummaryPage(store)
            LOOK_CARDS -> AppearanceCardsPage(store)
            LOOK_RANGES -> OfferedRangesPage(store)
            LOOK_METRICS -> OfferedMetricsPage(store)
            else -> LookRoot(kind, store) { page = it }
        }
    }
}

@Composable
private fun LookRoot(kind: LookSettings, store: SettingsStore, onPage: (String) -> Unit) {
    when (kind) {
        LookSettings.CARDS -> CardsLookPage(onPage)
        LookSettings.CHARTS -> AppearanceChartsPage(store) { onPage(if (it == "ranges") LOOK_RANGES else LOOK_METRICS) }
    }
}

/** Problem tiles and card look side by side */
@Composable
private fun CardsLookPage(onPage: (String) -> Unit) {
    LazyColumn(Modifier.fillMaxSize(), contentPadding = GroupedContentPadding, verticalArrangement = GroupedSpacing) {
        item {
            GroupedSection {
                PageRow(stringResource(R.string.problem_summary_title), Icons.Outlined.GridView) { onPage(LOOK_SUMMARY) }
                PageRow(stringResource(R.string.settings_cards), Icons.Outlined.ViewAgenda, showDivider = false) {
                    onPage(LOOK_CARDS)
                }
            }
        }
    }
}

private fun lookTitle(kind: LookSettings, page: String?): Int = when (page) {
    LOOK_SUMMARY -> R.string.problem_summary_title
    LOOK_CARDS -> R.string.settings_cards
    LOOK_RANGES -> R.string.settings_offered_ranges
    LOOK_METRICS -> R.string.settings_offered_metrics
    else -> when (kind) {
        LookSettings.CARDS -> R.string.card_look_title
        LookSettings.CHARTS -> R.string.settings_appearance_charts
    }
}

private const val LOOK_SUMMARY = "summary"
private const val LOOK_CARDS = "cards"
private const val LOOK_RANGES = "ranges"
private const val LOOK_METRICS = "metrics"
