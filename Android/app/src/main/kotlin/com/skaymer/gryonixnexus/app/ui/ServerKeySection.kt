package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.ConfirmAlert
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.secrets.AppIdentities
import com.skaymer.gryonixnexus.servercontrol.AccessGrantCommand
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.app.secrets.SecretStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** App SSH key rows for one server */
@Composable
fun ServerKeySection(
    deployment: Deployment,
    secrets: SecretStore,
    onCredentialsChanged: () -> Unit,
) {
    val clipboard = LocalClipboardManager.current
    val identities = remember(secrets) { AppIdentities(secrets) }
    var publicKey by remember(deployment.id) { mutableStateOf("") }
    var keyError by remember(deployment.id) { mutableStateOf<String?>(null) }
    var confirmingNewKey by remember(deployment.id) { mutableStateOf(false) }

    LaunchedEffect(deployment.id) {
        runCatching { withContext(Dispatchers.IO) { identities.publicKey(deployment.id) } }
            .onSuccess { publicKey = it; keyError = null }
            .onFailure { keyError = it.message ?: it::class.simpleName }
    }

    GroupedSection(
        header = stringResource(R.string.server_menu_key),
        footer = keyError ?: stringResource(R.string.access_key_hint),
    ) {
        if (publicKey.isNotEmpty()) {
            GroupedRow {
                SelectionContainer {
                    Text(
                        publicKey,
                        style = MaterialTheme.typography.bodySmall,
                        fontFamily = FontFamily.Monospace,
                        color = Gryonix.colors.secondaryLabel,
                        maxLines = 3,
                    )
                }
            }
            ActionRow(
                text = stringResource(R.string.access_copy_command),
                onClick = { clipboard.setText(AnnotatedString(AccessGrantCommand.command(publicKey))) },
            )
            ActionRow(
                text = stringResource(R.string.access_copy_key),
                onClick = { clipboard.setText(AnnotatedString(publicKey)) },
            )
        }
        ActionRow(
            text = stringResource(R.string.access_new_key),
            onClick = { confirmingNewKey = true },
            danger = true,
            showDivider = false,
        )
    }

    if (confirmingNewKey) {
        ConfirmAlert(
            title = stringResource(R.string.access_new_key_title),
            message = stringResource(R.string.access_new_key_warning),
            confirm = stringResource(R.string.access_new_key),
            destructive = true,
            onConfirm = {
                confirmingNewKey = false
                runCatching { identities.regenerate(deployment.id) }
                    .onSuccess {
                        publicKey = it.publicKeyOpenSSH
                        keyError = null
                        onCredentialsChanged()
                    }
                    .onFailure { keyError = it.message ?: it::class.simpleName }
            },
            onCancel = { confirmingNewKey = false },
        )
    }
}
