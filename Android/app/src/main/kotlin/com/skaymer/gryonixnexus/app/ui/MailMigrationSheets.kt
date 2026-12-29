package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationMailbox
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationStage
import com.skaymer.gryonixnexus.app.mail.MailMigrationViewModel
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.ConfirmAlert
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSSheet
import com.skaymer.gryonixnexus.app.ui.design.Metrics
import com.skaymer.gryonixnexus.app.ui.design.ValueRow
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.Deployment

@Composable
fun MailMigrationCard(onOpen: () -> Unit, showDivider: Boolean = true) {
    ValueRow(
        title = stringResource(R.string.migration_title),
        value = null,
        onClick = onOpen,
        showDivider = showDivider,
    )
}

@Composable
fun EngineAdminCard(onOpen: () -> Unit, showDivider: Boolean = true) {
    ValueRow(
        title = stringResource(R.string.engine_admin_title),
        value = null,
        onClick = onOpen,
        showDivider = showDivider,
    )
}

/** The address and login of Stalwart's own web admin */
@Composable
fun EngineAdminDialog(deployment: Deployment, migration: MailMigrationViewModel, onClose: () -> Unit) {
    val state by migration.state.collectAsState()
    val clipboard = LocalClipboardManager.current
    val context = androidx.compose.ui.platform.LocalContext.current
    var revealed by remember(deployment.id) { mutableStateOf(false) }
    val address = remember(deployment) {
        val site = com.skaymer.gryonixnexus.app.servers.WebSites.of(setOf(ServiceID.STALWART), deployment.serviceContext).firstOrNull()?.url
        com.skaymer.gryonixnexus.catalog.ServiceAdmin.url(site, "/admin")
    }
    LaunchedEffect(deployment.id) { migration.showAdminLogin(deployment) }
    IOSSheet(
        title = stringResource(R.string.engine_admin_title),
        onClose = { migration.hideAdminLogin(); onClose() },
        closeLabel = stringResource(R.string.containers_done),
    ) {
        state.errorMessage?.let { raw ->
            val message = if (state.agentOutdated) stringResource(R.string.system_update_agent_too_old) else raw
            Text(
                message,
                style = MaterialTheme.typography.bodySmall,
                color = Gryonix.colors.danger,
                modifier = Modifier.padding(horizontal = Metrics.listInset + 4.dp),
            )
        }
        SelectionContainer {
            GroupedSection(footer = stringResource(R.string.engine_admin_note)) {
                address?.let { url ->
                    GroupedRow(showDivider = state.adminLogin != null) {
                        Column {
                            Text(stringResource(R.string.engine_admin_address), style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.tertiaryLabel)
                            Text(url, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.label)
                        }
                    }
                }
                state.adminLogin?.let { login ->
                    GroupedRow {
                        Column {
                            Text(stringResource(R.string.engine_admin_username), style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.tertiaryLabel)
                            Text(login.username, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.label)
                            Text(stringResource(R.string.password_label), style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.tertiaryLabel)
                            Text(
                                if (revealed) login.password else "•".repeat(12),
                                style = MaterialTheme.typography.bodyMedium,
                                fontFamily = FontFamily.Monospace,
                                color = Gryonix.colors.label,
                            )
                        }
                    }
                }
            }
        }
        state.adminLogin?.let { login ->
            GroupedSection {
                ActionRow(
                    text = stringResource(if (revealed) R.string.engine_admin_hide else R.string.engine_admin_show),
                    onClick = { revealed = !revealed },
                )
                ActionRow(
                    text = stringResource(R.string.engine_admin_copy),
                    showDivider = address != null,
                    onClick = { clipboard.setText(AnnotatedString(login.password)) },
                )
                address?.let { url ->
                    ActionRow(
                        text = stringResource(R.string.engine_admin_open),
                        showDivider = false,
                        onClick = {
                            try {
                                context.startActivity(
                                    android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(url))
                                        .addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK),
                                )
                            } catch (_: android.content.ActivityNotFoundException) {
                            }
                        },
                    )
                }
            }
        }
    }
}

@Composable
fun MailMigrationDialog(
    deployment: Deployment,
    migration: MailMigrationViewModel,
    onShowDKIM: () -> Unit,
    onRemove: (ServiceID) -> Unit,
    onClose: () -> Unit,
) {
    val state by migration.state.collectAsState()
    val status = state.status
    var confirmFinish by remember(deployment.id) { mutableStateOf(false) }
    var confirmRollBack by remember(deployment.id) { mutableStateOf(false) }
    var confirmCancel by remember(deployment.id) { mutableStateOf(false) }
    var confirmRemove by remember(deployment.id) { mutableStateOf(false) }
    LaunchedEffect(deployment.id) { migration.load(deployment) }

    IOSSheet(
        title = stringResource(R.string.migration_title),
        onClose = onClose,
        closeLabel = stringResource(R.string.containers_done),
    ) {
        Text(
            stringResource(
                when (status.stage) {
                    MailMigrationStage.IDLE -> R.string.migration_intro_idle
                    MailMigrationStage.STARTED, MailMigrationStage.COPIED -> R.string.migration_intro_running
                    MailMigrationStage.FINALIZED -> R.string.migration_intro_done
                },
            ),
            style = MaterialTheme.typography.bodyMedium,
            color = Gryonix.colors.secondaryLabel,
            modifier = Modifier.padding(horizontal = Metrics.listInset + 4.dp),
        )
        state.busyText?.let { busy ->
            Column(Modifier.padding(horizontal = Metrics.listInset + 4.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                    CircularProgressIndicator(Modifier.size(16.dp), strokeWidth = 2.dp, color = Gryonix.colors.tertiaryLabel)
                    Text(busy, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.secondaryLabel)
                }
                state.progress?.takeIf { it.total > 0 }?.let { progress ->
                    LinearProgressIndicator(progress = { progress.done.toFloat() / progress.total.toFloat() })
                    Text(progress.mailbox, style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.tertiaryLabel)
                }
            }
        }
        state.errorMessage?.let { raw ->
            val message = if (state.agentOutdated) stringResource(R.string.system_update_agent_too_old) else raw
            Text(
                message,
                style = MaterialTheme.typography.bodySmall,
                color = Gryonix.colors.danger,
                modifier = Modifier.padding(horizontal = Metrics.listInset + 4.dp),
            )
        }
        when (status.stage) {
            MailMigrationStage.IDLE -> {
                val candidates = com.skaymer.gryonixnexus.agentcontrol.AgentMailMigration.targetsFrom(migration.sourceOf(deployment))
                val chosen = migration.targetOf(deployment)
                GroupedSection(header = stringResource(R.string.migration_move_to)) {
                    candidates.forEachIndexed { index, engine ->
                        val name = com.skaymer.gryonixnexus.catalog.ServiceRegistry.all.firstOrNull { it.id == engine }?.displayName ?: engine.rawValue
                        ActionRow(
                            text = if (engine == chosen) "\u2713 $name" else name,
                            enabled = !state.isBusy,
                            showDivider = index != candidates.lastIndex,
                            onClick = { migration.choose(engine) },
                        )
                    }
                }
                GroupedSection {
                    ActionRow(
                        text = stringResource(R.string.migration_start),
                        enabled = !state.isBusy && state.isLoaded,
                        showDivider = false,
                        onClick = { migration.start(deployment, migration.sourceOf(deployment)) },
                    )
                }
            }
            MailMigrationStage.STARTED, MailMigrationStage.COPIED -> {
                MailboxStatusSection(status.mailboxes)
                GroupedSection {
                    ActionRow(text = stringResource(R.string.migration_copy), enabled = !state.isBusy, onClick = { migration.copy(deployment) })
                    ActionRow(
                        text = stringResource(R.string.migration_show_passwords),
                        enabled = !state.isBusy,
                        onClick = { migration.showPasswords(deployment) },
                    )
                    ActionRow(text = stringResource(R.string.dkim_title), enabled = !state.isBusy, onClick = onShowDKIM, showDivider = false)
                }
                GroupedSection(footer = if (status.canFinalize) null else stringResource(R.string.migration_finish_locked)) {
                    ActionRow(
                        text = stringResource(R.string.migration_finish),
                        enabled = !state.isBusy && status.canFinalize,
                        onClick = { confirmFinish = true },
                    )
                    ActionRow(
                        text = stringResource(R.string.migration_cancel),
                        enabled = !state.isBusy,
                        danger = true,
                        showDivider = false,
                        onClick = { confirmCancel = true },
                    )
                }
            }
            MailMigrationStage.FINALIZED -> {
                MailboxStatusSection(status.mailboxes)
                if (migration.targetOf(deployment) == com.skaymer.gryonixnexus.agentcontrol.AgentMailMigration.ADMIN_ENGINE) {
                    GroupedSection {
                        ActionRow(text = stringResource(R.string.engine_admin_title), enabled = !state.isBusy, onClick = { migration.showAdminLogin(deployment) })
                    }
                }
                state.adminLogin?.let { EngineAdminDialog(deployment, migration) { migration.hideAdminLogin() } }
                GroupedSection {
                    ActionRow(text = stringResource(R.string.migration_roll_back), enabled = !state.isBusy, onClick = { confirmRollBack = true })
                    ActionRow(
                        text = stringResource(R.string.migration_remove_old),
                        enabled = !state.isBusy,
                        danger = true,
                        showDivider = false,
                        onClick = { confirmRemove = true },
                    )
                }
            }
        }
    }

    state.passwords?.let { rows ->
        val clipboard = LocalClipboardManager.current
        IOSSheet(
            title = stringResource(R.string.migration_passwords_title),
            onClose = { migration.hidePasswords() },
            closeLabel = stringResource(R.string.containers_done),
        ) {
            SelectionContainer {
                GroupedSection(footer = stringResource(R.string.migration_passwords_note)) {
                    rows.forEachIndexed { index, row ->
                        GroupedRow(showDivider = index != rows.lastIndex) {
                            Column {
                                Text(row.address, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.label)
                                Text(
                                    row.password,
                                    style = MaterialTheme.typography.bodyMedium,
                                    fontFamily = FontFamily.Monospace,
                                    color = Gryonix.colors.label,
                                )
                            }
                        }
                    }
                }
            }
            GroupedSection {
                ActionRow(
                    text = stringResource(R.string.migration_copy_all),
                    showDivider = false,
                    onClick = {
                        clipboard.setText(AnnotatedString(rows.joinToString("\n") { "${it.address}: ${it.password}" }))
                    },
                )
            }
        }
    }
    if (confirmFinish) {
        ConfirmAlert(
            title = stringResource(R.string.migration_finish_title),
            message = stringResource(R.string.migration_finish_message),
            confirm = stringResource(R.string.migration_finish),
            cancel = stringResource(R.string.containers_cancel),
            onConfirm = {
                confirmFinish = false
                migration.finalize(deployment)
            },
            onCancel = { confirmFinish = false },
        )
    }
    if (confirmRollBack) {
        ConfirmAlert(
            title = stringResource(R.string.migration_rollback_title),
            message = stringResource(R.string.migration_rollback_message),
            confirm = stringResource(R.string.migration_roll_back),
            cancel = stringResource(R.string.containers_cancel),
            onConfirm = {
                confirmRollBack = false
                migration.rollBack(deployment)
            },
            onCancel = { confirmRollBack = false },
        )
    }
    if (confirmCancel) {
        ConfirmAlert(
            title = stringResource(R.string.migration_cancel),
            message = stringResource(R.string.migration_cancel_message),
            confirm = stringResource(R.string.migration_cancel),
            cancel = stringResource(R.string.containers_cancel),
            destructive = true,
            onConfirm = {
                confirmCancel = false
                migration.cancel(deployment) { onRemove(it) }
            },
            onCancel = { confirmCancel = false },
        )
    }
    if (confirmRemove) {
        ConfirmAlert(
            title = stringResource(R.string.migration_remove_old),
            message = stringResource(R.string.migration_remove_message),
            confirm = stringResource(R.string.migration_remove_old),
            cancel = stringResource(R.string.containers_cancel),
            destructive = true,
            onConfirm = {
                confirmRemove = false
                onRemove(migration.sourceOf(deployment))
            },
            onCancel = { confirmRemove = false },
        )
    }
}

@Composable
private fun MailboxStatusSection(mailboxes: List<MailMigrationMailbox>) {
    GroupedSection(header = stringResource(R.string.mailboxes)) {
        mailboxes.forEachIndexed { index, mailbox ->
            GroupedRow(showDivider = index != mailboxes.lastIndex) {
                Column(Modifier.weight(1f)) {
                    Text(mailbox.address, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.label)
                    Text(
                        stringResource(R.string.migration_messages_count, mailbox.copiedMessages.toInt(), mailbox.sourceMessages.toInt()),
                        style = MaterialTheme.typography.bodySmall,
                        color = Gryonix.colors.secondaryLabel,
                    )
                    if (mailbox.detail.isNotEmpty()) {
                        Text(mailbox.detail, style = MaterialTheme.typography.bodySmall, color = Gryonix.colors.danger)
                    }
                }
                Text(
                    if (mailbox.verified) "✓" else "…",
                    color = if (mailbox.verified) Gryonix.colors.accent else Gryonix.colors.tertiaryLabel,
                )
            }
        }
    }
}
