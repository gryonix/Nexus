package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import java.text.Normalizer

/** A settings page and the words that lead to it */
class SettingsSearchEntry(@StringRes val title: Int, val page: String, @StringRes val words: List<Int> = emptyList())

object SettingsSearch {
    /** Matches ignoring case and accents */
    fun matches(query: String, texts: List<String>): Boolean {
        val wanted = fold(query)
        return wanted.isNotEmpty() && texts.any { fold(it).contains(wanted) }
    }

    private fun fold(text: String): String =
        Normalizer.normalize(text.trim().lowercase(), Normalizer.Form.NFD).replace(Regex("\\p{M}+"), "")
}

/** Pages whose name or contents mention the query */
@Composable
internal fun SettingsSearchResults(query: String, entries: List<SettingsSearchEntry>, onOpen: (String) -> Unit) {
    val context = LocalContext.current
    val found = entries.filter { entry ->
        SettingsSearch.matches(query, (listOf(entry.title) + entry.words).map { context.getString(it) })
    }
    if (found.isEmpty()) {
        androidx.compose.material3.Text(
            stringResource(R.string.settings_search_none, query),
            color = com.skaymer.gryonixnexus.app.ui.design.Gryonix.colors.secondaryLabel,
        )
        return
    }
    GroupedSection {
        found.forEachIndexed { index, entry ->
            PageRow(stringResource(entry.title), showDivider = index != found.lastIndex) { onOpen(entry.page) }
        }
    }
}
