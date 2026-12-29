package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.PendingChangesBar
import com.skaymer.gryonixnexus.app.ui.design.PendingChangesText
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.servercontrol.Deployment
import gryonixnexusd.v1.AudioOutput

/** Chooses the sound card Spotify Connect plays through */
@Composable
fun SpotifyOutputRows(
    service: ManagedService,
    deployment: Deployment,
    audioOutputs: (suspend (Deployment) -> List<AudioOutput>)?,
    reapply: (Deployment, ManagedService) -> Unit,
) {
    val current = deployment.serviceSettings
    val saved = current.spotifyOutput.ifEmpty { "default" }
    var output by remember(deployment.id, current) { mutableStateOf(saved) }
    var mixer by remember(deployment.id, current) { mutableStateOf(current.spotifyMixer) }
    var outputs by remember { mutableStateOf<List<AudioOutput>?>(null) }
    var failed by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(deployment.id) {
        runCatching { audioOutputs?.invoke(deployment).orEmpty() }
            .onSuccess { outputs = it }.onFailure { failed = it.message ?: it.toString() }
    }
    Column {
        val missing = outputs?.takeIf { saved != "default" && it.none { card -> card.device == saved } }
        if (missing != null) {
            androidx.compose.material3.Text(
                stringResource(R.string.speaker_card_missing, cardName(saved)),
                style = androidx.compose.material3.MaterialTheme.typography.bodyMedium,
                color = com.skaymer.gryonixnexus.app.ui.design.Gryonix.colors.warning,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
            )
        }
        OutputRows(outputs, failed, output, mixer, onOutput = { output = it }, onMixer = { mixer = it })
        Box(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp), contentAlignment = Alignment.Center) {
            PendingChangesBar(
                visible = output != saved || mixer != current.spotifyMixer,
                text = PendingChangesText(
                    stringResource(R.string.speaker_restart),
                    stringResource(R.string.speaker_restart_note),
                    stringResource(R.string.pending_changes_cancel),
                ),
                onApply = {
                    val changed = current.copy(spotifyOutput = output, spotifyMixer = mixer)
                    reapply(deployment.copy(serviceSettings = changed), service)
                },
                onRevert = { output = saved; mixer = current.spotifyMixer },
            )
        }
    }
}

/** The card part of an ALSA device name */
internal fun cardName(device: String): String =
    device.substringAfter("CARD=", device).substringBefore(",")
