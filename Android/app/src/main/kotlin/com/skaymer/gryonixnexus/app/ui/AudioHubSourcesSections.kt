package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.FieldRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.catalog.services.ShairportSyncService
import com.skaymer.gryonixnexus.servercontrol.AudioHubSources
import gryonixnexusd.v1.AudioOutput

/** Settings of the hub's Spotify, AirPlay and music library players */
@Composable
internal fun AudioHubSourcesSections(
    saved: AudioHubSources,
    draft: AudioHubSources,
    outputs: List<AudioOutput>?,
    outputsFailed: String?,
    edit: (AudioHubSources) -> Unit,
) {
    if (saved.hasSpotify) {
        PlayerSection("spotify", "Spotify", stringResource(R.string.audio_hub_spotify_note), AudioHubPlayerCatalog.spotify, saved, draft, edit) {
            SpotifyHubOutput(outputs, outputsFailed, draft, edit)
        }
    }
    if (saved.hasAirPlay) {
        PlayerSection("airplay", "AirPlay", stringResource(R.string.audio_hub_airplay_note), AudioHubPlayerCatalog.airPlay, saved, draft, edit)
    }
    if (saved.hasLibrary) {
        PlayerSection("mpd", "MPD", stringResource(R.string.audio_hub_library_note), AudioHubPlayerCatalog.library, saved, draft, edit)
    }
}

@Composable
private fun PlayerSection(
    prefix: String,
    header: String,
    note: String,
    rows: List<SpeakerSetting>,
    saved: AudioHubSources,
    draft: AudioHubSources,
    edit: (AudioHubSources) -> Unit,
    extra: (@Composable ColumnScope.() -> Unit)? = null,
) {
    val lead = "$prefix."
    val values = draft.values.filterKeys { it.startsWith(lead) }.mapKeys { it.key.removePrefix(lead) }
    GroupedSection(header = header, note = note) {
        FieldRow(
            label = stringResource(R.string.airplay_name), value = draft.values["${lead}name"].orEmpty(),
            onValueChange = { edit(draft.with("${lead}name", it)) },
            placeholder = saved.values["${lead}name"].orEmpty(),
        )
        extra?.invoke(this)
        rows.forEachIndexed { index, setting ->
            SettingRow(setting, values, index < rows.lastIndex) { fresh ->
                edit(AudioHubSources(draft.values + fresh.mapKeys { lead + it.key }))
            }
        }
    }
}

@Composable
private fun ColumnScope.SpotifyHubOutput(
    outputs: List<AudioOutput>?,
    failed: String?,
    draft: AudioHubSources,
    edit: (AudioHubSources) -> Unit,
) {
    val output = ShairportSyncService.listedDevice(draft.values["spotify.device"].orEmpty())
    val mixer = draft.values["spotify.mixer"].orEmpty()
    fun write(newOutput: String, newMixer: String) {
        val keys = ShairportSyncService.hubSpotifyOutput(newOutput, newMixer, draft.values["spotify.volume_controller"].orEmpty())
        edit(AudioHubSources(draft.values + keys.mapKeys { "spotify.${it.key}" }))
    }
    OutputRows(outputs, failed, output, mixer, onOutput = { write(it, mixer) }, onMixer = { write(output, it) },
        onChoice = { chosen, fitting -> write(chosen, fitting) })
}
