package com.skaymer.gryonixnexus.app.ui

import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.res.stringResource
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.agentclient.AgentRefusals
import com.skaymer.gryonixnexus.app.ui.design.AlertAction
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSAlert

/** The container name a refusal asks to remove, or null */
internal fun blockingContainer(error: String?): String? =
    error?.let { AgentRefusals.find(it) }
        ?.takeIf { it.reason == "install.container_name_taken" }
        ?.args?.firstOrNull()

/** Offers to remove the container that blocks an install */
@Composable
fun RemoveContainerAction(error: String?, onRemove: (String) -> Unit) {
    val name = blockingContainer(error) ?: return
    var asking by rememberSaveable { mutableStateOf(false) }
    TextButton(onClick = { asking = true }) {
        Text(stringResource(R.string.remove_container_action), color = Gryonix.colors.danger)
    }
    if (asking) {
        IOSAlert(
            title = stringResource(R.string.remove_container_title, name),
            message = stringResource(R.string.remove_container_message),
            onDismiss = { asking = false },
            actions = listOf(
                AlertAction(stringResource(R.string.containers_cancel)) { asking = false },
                AlertAction(stringResource(R.string.remove_container_confirm), destructive = true, preferred = true) {
                    asking = false
                    onRemove(name)
                },
            ),
        )
    }
}
