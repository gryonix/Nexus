package com.skaymer.gryonixnexus.app.ui

import com.skaymer.gryonixnexus.app.shell.ServerQuickAction
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.padding
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.servers.ServerTint
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.MetricsIndicatorStyle
import com.skaymer.gryonixnexus.servercontrol.ServerCardDensity
import com.skaymer.gryonixnexus.servercontrol.ServerCardSize

/** Which list the open menu is showing */
private enum class CardMenuPage { ROOT, LOOK, DENSITY, SIZE, INDICATOR, COLOR, ICON, REBOOT }

@Composable
fun ServerCardMenu(
    expanded: Boolean,
    name: String,
    size: ServerCardSize?,
    density: ServerCardDensity?,
    style: MetricsIndicatorStyle?,
    tint: String?,
    icon: String?,
    onDismiss: () -> Unit,
    onSize: (ServerCardSize?) -> Unit,
    onDensity: (ServerCardDensity?) -> Unit,
    onIndicator: (MetricsIndicatorStyle?) -> Unit,
    onTint: (String?) -> Unit,
    onIcon: (String?) -> Unit,
    /** The server the menu belongs to */
    deployment: Deployment,
    onForget: () -> Unit,
    onExport: () -> Unit,
    /** Addresses, passwords and pinned host keys — see `ConnectionEdit` */
    onConnection: () -> Unit,
    reachable: Boolean = true,
    onQuick: (ServerQuickAction) -> Unit = {},
) {
    var page by remember { mutableStateOf(CardMenuPage.ROOT) }
    LaunchedEffect(expanded) { if (!expanded) page = CardMenuPage.ROOT }

    var confirming by remember { mutableStateOf(false) }

    DropdownMenu(expanded = expanded, onDismissRequest = onDismiss) {
        when (page) {
            CardMenuPage.ROOT -> {
                QuickActionItems(deployment, reachable, onPick = { onDismiss(); onQuick(it) }) { page = CardMenuPage.REBOOT }
                HorizontalDivider()
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.settings_appearance)) },
                    onClick = { page = CardMenuPage.LOOK }
                )
                HorizontalDivider()
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.server_settings)) },
                    onClick = { onDismiss(); onConnection() }
                )
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_export)) },
                    onClick = { onDismiss(); onExport() }
                )
                HorizontalDivider()
                DropdownMenuItem(
                    text = {
                        Text(
                            stringResource(R.string.card_delete),
                            color = MaterialTheme.colorScheme.error
                        )
                    },
                    onClick = { onDismiss(); confirming = true }
                )
            }
            CardMenuPage.LOOK -> {
                BackItem(stringResource(R.string.settings_appearance)) { page = CardMenuPage.ROOT }
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_density)) },
                    onClick = { page = CardMenuPage.DENSITY }
                )
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_size)) },
                    onClick = { page = CardMenuPage.SIZE }
                )
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_indicator)) },
                    onClick = { page = CardMenuPage.INDICATOR }
                )
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_color)) },
                    onClick = { page = CardMenuPage.COLOR }
                )
                DropdownMenuItem(
                    text = { Text(stringResource(R.string.card_icon)) },
                    onClick = { page = CardMenuPage.ICON }
                )
            }
            CardMenuPage.REBOOT -> {
                BackItem(stringResource(R.string.actions_reboot_confirm)) { page = CardMenuPage.ROOT }
                deployment.nodes.forEach { node ->
                    DropdownMenuItem(
                        text = { Text(rebootTitle(node), color = MaterialTheme.colorScheme.error) },
                        onClick = { onDismiss(); onQuick(ServerQuickAction.Reboot(node.sshHost)) },
                    )
                }
            }
            CardMenuPage.DENSITY -> {
                BackItem(stringResource(R.string.card_density)) { page = CardMenuPage.LOOK }
                Choice(stringResource(R.string.card_default), density == null) {
                    onDensity(null); onDismiss()
                }
                Choice(stringResource(R.string.card_density_large), density == ServerCardDensity.LARGE) {
                    onDensity(ServerCardDensity.LARGE); onDismiss()
                }
                Choice(stringResource(R.string.card_density_small), density == ServerCardDensity.SMALL) {
                    onDensity(ServerCardDensity.SMALL); onDismiss()
                }
            }
            CardMenuPage.SIZE -> {
                BackItem(stringResource(R.string.card_size)) { page = CardMenuPage.LOOK }
                Choice(stringResource(R.string.card_default), size == null) {
                    onSize(null); onDismiss()
                }
                Choice(stringResource(R.string.card_wide), size == ServerCardSize.WIDE) {
                    onSize(ServerCardSize.WIDE); onDismiss()
                }
                Choice(stringResource(R.string.card_compact), size == ServerCardSize.COMPACT) {
                    onSize(ServerCardSize.COMPACT); onDismiss()
                }
            }
            CardMenuPage.INDICATOR -> {
                BackItem(stringResource(R.string.card_indicator)) { page = CardMenuPage.LOOK }
                Choice(stringResource(R.string.card_default), style == null) {
                    onIndicator(null); onDismiss()
                }
                MetricsIndicatorStyle.entries.forEach { option ->
                    Choice(stringResource(option.labelRes), style == option) {
                        onIndicator(option); onDismiss()
                    }
                }
            }
            CardMenuPage.COLOR -> {
                BackItem(stringResource(R.string.card_color)) { page = CardMenuPage.LOOK }
                Choice(stringResource(R.string.tint_default), tint == null) {
                    onTint(null); onDismiss()
                }
                ServerTint.entries.forEach { option ->
                    Choice(
                        label = stringResource(option.labelRes),
                        chosen = ServerTint.of(tint) == option,
                        swatch = option,
                    ) { onTint(option.raw); onDismiss() }
                }
            }
            CardMenuPage.ICON -> {
                BackItem(stringResource(R.string.card_icon)) { page = CardMenuPage.LOOK }
                ServerIconPicker(
                    icon, ServerTint.of(tint).composeColor(),
                    Modifier.padding(horizontal = 12.dp, vertical = 8.dp).widthIn(max = 220.dp),
                ) { onIcon(it); onDismiss() }
            }
        }
    }

    if (confirming) {
        ServerRemovalDialog(
            deployment = deployment,
            onRemoved = { confirming = false; onForget() },
            onCancel = { confirming = false },
        )
    }
}

@Composable
private fun BackItem(title: String, onClick: () -> Unit) {
    DropdownMenuItem(
        text = { Text(title, style = MaterialTheme.typography.titleSmall) },
        leadingIcon = {
            Icon(
                Icons.AutoMirrored.Filled.ArrowBack,
                contentDescription = stringResource(R.string.card_menu_back)
            )
        },
        onClick = onClick
    )
}

@Composable
private fun Choice(
    label: String,
    chosen: Boolean,
    swatch: ServerTint? = null,
    onClick: () -> Unit,
) {
    DropdownMenuItem(
        text = { Text(label) },
        leadingIcon = {
            if (swatch != null) {
                Box(Modifier.size(16.dp).background(swatch.composeColor(), CircleShape))
            } else {
                Box(Modifier.size(24.dp))
            }
        },
        trailingIcon = { if (chosen) Icon(Icons.Filled.Check, contentDescription = null) },
        onClick = onClick
    )
}

/** Terminal, updates and reboot at the top of the menu */
@Composable
private fun QuickActionItems(
    deployment: Deployment,
    reachable: Boolean,
    onPick: (ServerQuickAction) -> Unit,
    onChooseMachine: () -> Unit,
) {
    DropdownMenuItem(
        text = { Text(stringResource(R.string.tab_terminal)) },
        enabled = reachable,
        onClick = { onPick(ServerQuickAction.Terminal) },
    )
    DropdownMenuItem(
        text = { Text(stringResource(R.string.updates)) },
        enabled = reachable,
        onClick = { onPick(ServerQuickAction.Updates) },
    )
    val single = deployment.nodes.singleOrNull()
    DropdownMenuItem(
        text = { Text(stringResource(R.string.actions_reboot_confirm)) },
        enabled = reachable && deployment.nodes.isNotEmpty(),
        onClick = { if (single != null) onPick(ServerQuickAction.Reboot(single.sshHost)) else onChooseMachine() },
    )
}
