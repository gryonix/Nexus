package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.catalog.services.ShairportSyncOptions
import com.skaymer.gryonixnexus.servercontrol.Deployment

/** Switching the speaker on and off with a packaged player */
@Composable
fun ServicePowerRows(
    service: ManagedService,
    deployment: Deployment,
    reapply: (Deployment, ManagedService) -> Unit,
) {
    val current = deployment.serviceSettings
    var values by remember(deployment.id, current) { mutableStateOf(powerValues(current.powerOptions)) }
    val text = ShairportSyncOptions.text(values)
    Column {
        SpeakerPowerRows(false, values, true) { values = it }
        RowPendingBar(
            visible = text != current.powerOptions,
            apply = stringResource(R.string.speaker_restart),
            note = stringResource(R.string.speaker_restart_note),
            onApply = { reapply(deployment.copy(serviceSettings = current.copy(powerOptions = text)), service) },
            onRevert = { values = powerValues(current.powerOptions) },
        )
    }
}

private fun powerValues(options: String): Map<String, String> =
    ShairportSyncOptions.parsed(options).toMap()
