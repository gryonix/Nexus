package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.agentcontrol.AgentServiceUsers
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.ConfirmAlert
import com.skaymer.gryonixnexus.app.ui.design.FieldRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSSheet
import com.skaymer.gryonixnexus.app.ui.design.Metrics
import com.skaymer.gryonixnexus.app.ui.design.PendingChangesBar
import com.skaymer.gryonixnexus.app.ui.design.PendingChangesText
import com.skaymer.gryonixnexus.app.ui.design.SheetAction
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.app.ui.design.ValueRow
import com.skaymer.gryonixnexus.app.ui.design.WheelRow
import com.skaymer.gryonixnexus.servercontrol.Deployment
import gryonixnexusd.v1.CreateServiceUserRequest
import gryonixnexusd.v1.ServiceUser

@Composable
fun ServiceUsersRows(
    serviceId: String,
    name: String,
    deployment: Deployment,
    api: (suspend (Deployment) -> AgentServiceUsers)?,
    savePassword: (suspend (Deployment, String, String, String, String) -> Boolean)? = null,
) {
    if (api == null || !deployment.usesAgent) return
    val scope = rememberCoroutineScope()
    val controller = remember(deployment.id, serviceId) {
        val saver: (suspend (String, String) -> Boolean)? = savePassword?.let { save ->
            { login, password -> save(deployment, serviceId, name, login, password) }
        }
        ServiceUsersController({ api(deployment) }, serviceId, scope, saver)
    }
    var open by remember(deployment.id, serviceId) { mutableStateOf(false) }
    LaunchedEffect(deployment.id, serviceId) { controller.probe() }
    if (!controller.caps.supported) return
    ValueRow(stringResource(R.string.users_title), null, { open = true })
    if (open) ServiceUsersSheet(name, controller) { open = false }
}

/** Every user of one service */
@Composable
internal fun ServiceUsersSheet(name: String, controller: ServiceUsersController, onClose: () -> Unit) {
    var adding by remember { mutableStateOf(false) }
    var openId by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(controller) { controller.load() }
    IOSSheet(
        title = name,
        onClose = onClose,
        closeLabel = stringResource(R.string.close),
        action = if (controller.caps.can_create) {
            SheetAction(stringResource(R.string.users_add), enabled = !controller.working, onSelect = { adding = true })
        } else null,
    ) {
        if (controller.asksForToken) {
            AdminTokenSection(controller)
        } else {
            controller.refusal?.let { RefusalText(it) }
        }
        GroupedSection(footer = controller.failure ?: stringResource(R.string.users_footer)) {
            when {
                !controller.loaded -> StatusLine(stringResource(R.string.users_loading))
                controller.users.isEmpty() -> StatusLine(stringResource(R.string.users_none))
                else -> controller.users.forEachIndexed { index, user ->
                    UserRow(user, index < controller.users.lastIndex) { openId = user.id }
                }
            }
        }
    }
    if (adding) AddServiceUserSheet(controller) { adding = false }
    openId?.let { id -> ServiceUserDetailSheet(controller, id) { openId = null } }
}

@Composable
private fun AdminTokenSection(controller: ServiceUsersController) {
    var token by remember { mutableStateOf("") }
    val refused = controller.refusal == "admin_login_failed"
    GroupedSection(
        header = stringResource(R.string.users_token_title),
        note = stringResource(if (refused) R.string.users_token_refused else R.string.users_token_note),
    ) {
        FieldRow(
            label = stringResource(R.string.users_token_title), value = token, onValueChange = { token = it },
            visualTransformation = PasswordVisualTransformation(),
        )
        ActionRow(
            stringResource(R.string.users_token_save),
            { controller.saveToken(token.trim()) { saved -> if (saved) token = "" } },
            enabled = token.isNotBlank() && !controller.working, showDivider = false,
        )
    }
}

@Composable
private fun StatusLine(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.bodyMedium,
        color = Gryonix.colors.secondaryLabel,
        modifier = Modifier.padding(horizontal = Metrics.listInset + 4.dp, vertical = 8.dp),
    )
}

@Composable
private fun RefusalText(code: String) {
    Text(
        stringResource(refusalText(code)),
        style = MaterialTheme.typography.bodySmall,
        color = Gryonix.colors.danger,
        modifier = Modifier.padding(horizontal = Metrics.listInset + 4.dp, vertical = 4.dp),
    )
}

@Composable
private fun UserRow(user: ServiceUser, divider: Boolean, onClick: () -> Unit) {
    val colors = Gryonix.colors
    GroupedRow(onClick = onClick, showDivider = divider) {
        Column(Modifier.weight(1f)) {
            Text(
                user.shownName(),
                style = MaterialTheme.typography.bodyLarge,
                color = if (user.enabled) colors.label else colors.tertiaryLabel,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                userDetails(user),
                style = MaterialTheme.typography.bodySmall,
                color = colors.secondaryLabel,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (user.quota_bytes > 0) QuotaBar(user)
        }
    }
}

@Composable
private fun userDetails(user: ServiceUser): String {
    val badges = buildList {
        if (user.role == ADMIN) add(stringResource(R.string.users_role_admin))
        if (user.is_self) add(stringResource(R.string.users_badge_self))
        if (!user.enabled) add(stringResource(R.string.users_badge_off))
    }
    val names = listOf(user.login, user.email).filter { it.isNotEmpty() }.distinct()
    return (if (user.display_name.isEmpty() && names.size == 1) badges else names + badges).joinToString(" · ")
}

@Composable
private fun QuotaBar(user: ServiceUser) {
    val share = (user.used_bytes.toFloat() / user.quota_bytes).coerceIn(0f, 1f)
    Column(Modifier.padding(top = 4.dp)) {
        LinearProgressIndicator(progress = { share }, modifier = Modifier.fillMaxWidth())
        Text(
            "${sizeText(user.used_bytes)} / ${sizeText(user.quota_bytes)}",
            style = MaterialTheme.typography.labelSmall,
            color = Gryonix.colors.secondaryLabel,
        )
    }
}

/** One user: edits wait in the bar until applied */
@Composable
internal fun ServiceUserDetailSheet(controller: ServiceUsersController, userId: String, onClose: () -> Unit) {
    val user = controller.users.firstOrNull { it.id == userId } ?: return
    val caps = controller.caps
    var edit by remember(userId) { mutableStateOf(UserEdit.of(user)) }
    var confirming by remember { mutableStateOf(false) }
    val copySecret = rememberSecretClipboard()
    IOSSheet(
        title = user.shownName(),
        onClose = onClose,
        closeLabel = stringResource(R.string.close),
        bottomBar = {
            PendingChangesBar(
                visible = edit != UserEdit.of(user),
                text = PendingChangesText(
                    apply = stringResource(R.string.users_apply),
                    note = stringResource(R.string.users_apply_note),
                    cancel = stringResource(R.string.pending_changes_cancel),
                ),
                onApply = { controller.apply(edit, user) { edit = UserEdit.of(controller.userOrNull(userId) ?: user) } },
                onRevert = { edit = UserEdit.of(user) },
            )
        },
    ) {
        controller.refusal?.let { RefusalText(it) }
        GroupedSection(footer = if (user.is_self) stringResource(R.string.users_self_note) else null) {
            ValueRow(stringResource(R.string.users_login), user.login, null, showDivider = user.email.isNotEmpty() && user.email != user.login)
            if (user.email.isNotEmpty() && user.email != user.login) {
                ValueRow(stringResource(R.string.users_email), user.email, null, showDivider = false)
            }
        }
        if (caps.can_set_password) {
            PasswordSection(edit.password, { edit = edit.copy(password = it) }, copySecret, controller, user.login)
        }
        AccessSection(controller, user, edit) { edit = it }
        if (caps.can_set_quota) QuotaSection(edit) { edit = it }
        if (caps.can_delete && !user.is_self) {
            GroupedSection {
                ActionRow(stringResource(R.string.users_delete), { confirming = true }, danger = true, showDivider = false)
            }
        }
    }
    if (confirming) {
        ConfirmAlert(
            title = stringResource(R.string.users_delete_title),
            message = stringResource(R.string.users_delete_message, user.shownName()),
            confirm = stringResource(R.string.users_delete_confirm),
            cancel = stringResource(R.string.containers_cancel),
            destructive = true,
            onConfirm = { confirming = false; controller.delete(user) { if (it) onClose() } },
            onCancel = { confirming = false },
        )
    }
}

@Composable
private fun PasswordSection(
    password: String,
    onChange: (String) -> Unit,
    copy: (String) -> Unit,
    controller: ServiceUsersController,
    login: String,
) {
    var revealed by remember { mutableStateOf(false) }
    GroupedSection(header = stringResource(R.string.users_password), note = stringResource(R.string.users_password_note)) {
        FieldRow(
            label = stringResource(R.string.users_new_password),
            value = password,
            onValueChange = onChange,
            visualTransformation = if (revealed) VisualTransformation.None else PasswordVisualTransformation(),
        )
        PasswordGeneratorRows(password, stringResource(R.string.users_generate)) { onChange(it); revealed = true }
        if (password.isNotEmpty()) {
            ActionRow(stringResource(R.string.users_copy), { copy(password) }, showDivider = controller.canSaveToPasswords)
        }
        if (controller.canSaveToPasswords) {
            SaveToPasswordsRow(password, login) { controller.saveToPasswords(login, password) }
        }
    }
}

@Composable
private fun AccessSection(controller: ServiceUsersController, user: ServiceUser, edit: UserEdit, onChange: (UserEdit) -> Unit) {
    val caps = controller.caps
    if (caps.roles.isEmpty() && !caps.can_set_enabled) return
    GroupedSection {
        if (caps.roles.isNotEmpty()) {
            RolePicker(caps.roles, edit.role, enabled = !user.is_self, divider = caps.can_set_enabled) {
                onChange(edit.copy(role = it))
            }
        }
        if (caps.can_set_enabled) {
            ToggleRow(stringResource(R.string.users_enabled), edit.enabled, { onChange(edit.copy(enabled = it)) },
                enabled = !user.is_self, showDivider = false)
        }
    }
}

@Composable
private fun RolePicker(roles: List<String>, role: String, enabled: Boolean, divider: Boolean, onChoose: (String) -> Unit) {
    val labels = roles.map { roleTitle(it) }
    WheelRow(
        title = stringResource(R.string.users_role),
        choices = labels,
        selected = roles.indexOf(role),
        onSelect = { if (enabled) onChoose(roles[it]) },
        showDivider = divider,
    )
}

@Composable
private fun QuotaSection(edit: UserEdit, onChange: (UserEdit) -> Unit) {
    val choices = quotaChoices(edit.quotaBytes)
    val none = stringResource(R.string.users_quota_none)
    GroupedSection {
        WheelRow(
            title = stringResource(R.string.users_quota),
            choices = choices.map { if (it == 0L) none else sizeText(it) },
            selected = choices.indexOf(edit.quotaBytes),
            onSelect = { onChange(edit.copy(quotaBytes = choices[it])) },
            showDivider = false,
            infoNote = stringResource(R.string.users_quota_info),
        )
    }
}

@Composable
private fun roleTitle(role: String): String = when (role) {
    ADMIN -> stringResource(R.string.users_role_admin)
    "user" -> stringResource(R.string.users_role_user)
    "pending" -> stringResource(R.string.users_role_pending)
    "player" -> stringResource(R.string.users_role_player)
    "operator" -> stringResource(R.string.users_role_operator)
    "default" -> stringResource(R.string.users_role_default)
    "manager" -> stringResource(R.string.users_role_manager)
    "viewer" -> stringResource(R.string.users_role_viewer)
    else -> role
}

/** Creates a user, then shows the password once */
@Composable
internal fun AddServiceUserSheet(controller: ServiceUsersController, onClose: () -> Unit) {
    val caps = controller.caps
    var login by remember { mutableStateOf("") }
    var name by remember { mutableStateOf("") }
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var role by remember { mutableStateOf(caps.roles.lastOrNull().orEmpty()) }
    var revealed by remember { mutableStateOf(false) }
    var created by remember { mutableStateOf(false) }
    val copySecret = rememberSecretClipboard()
    val canSubmit = login.isNotEmpty() && (!caps.can_set_password || password.length >= 8) && !controller.working
    IOSSheet(
        title = stringResource(if (created) R.string.users_created else R.string.users_new),
        onClose = onClose,
        closeLabel = stringResource(R.string.close),
        action = if (created) null else SheetAction(stringResource(R.string.users_create), enabled = canSubmit, onSelect = {
            val request = CreateServiceUserRequest(
                login = login.trim(), display_name = name,
                email = if (caps.user_id_is_email) login.trim() else email,
                password = if (caps.can_set_password) password else "", role = role,
            )
            controller.create(request) { created = it }
        }),
    ) {
        if (created) {
            CreatedSection(login.trim(), password.takeIf { caps.can_set_password }, copySecret, controller)
            return@IOSSheet
        }
        controller.refusal?.let { RefusalText(it) }
        GroupedSection {
            FieldRow(stringResource(if (caps.user_id_is_email) R.string.users_email else R.string.users_login), login, { login = it })
            FieldRow(stringResource(R.string.users_display_name), name, { name = it }, showDivider = !caps.user_id_is_email || caps.roles.isNotEmpty())
            if (!caps.user_id_is_email) {
                val label = if (caps.needs_email) R.string.users_email else R.string.users_email_optional
                FieldRow(stringResource(label), email, { email = it }, showDivider = caps.roles.isNotEmpty())
            }
            if (caps.roles.isNotEmpty()) RolePicker(caps.roles, role, enabled = true, divider = false) { role = it }
        }
        if (caps.can_set_password) {
            GroupedSection(header = stringResource(R.string.users_password), note = stringResource(R.string.users_password_note)) {
                FieldRow(
                    label = stringResource(R.string.users_password), value = password, onValueChange = { password = it },
                    visualTransformation = if (revealed) VisualTransformation.None else PasswordVisualTransformation(),
                )
                PasswordGeneratorRows(password, stringResource(R.string.users_generate)) { password = it; revealed = true }
                if (controller.canSaveToPasswords) {
                    SaveToPasswordsRow(password, login.trim(), showDivider = false) {
                        controller.saveToPasswords(login.trim(), password)
                    }
                }
            }
        }
    }
}

@Composable
private fun CreatedSection(
    login: String,
    password: String?,
    copy: (String) -> Unit,
    controller: ServiceUsersController,
) {
    if (password == null) {
        GroupedSection(header = stringResource(R.string.users_invited), note = stringResource(R.string.users_invited_note)) {
            ValueRow(stringResource(R.string.users_email), login, null, showDivider = false)
        }
        return
    }
    GroupedSection(header = stringResource(R.string.users_created), note = stringResource(R.string.users_created_note)) {
        ValueRow(stringResource(R.string.users_login), login, null)
        ValueRow(stringResource(R.string.users_password), password, null)
        ActionRow(stringResource(R.string.users_copy), { copy(password) }, showDivider = controller.canSaveToPasswords)
        if (controller.canSaveToPasswords) {
            SaveToPasswordsRow(password, login) { controller.saveToPasswords(login, password) }
        }
    }
}

private fun ServiceUser.shownName(): String = display_name.ifEmpty { login }

private const val ADMIN = "admin"
private const val GIGABYTE = 1L shl 30
private const val MEGABYTE = 1L shl 20
private val QUOTA_GIGABYTES = listOf(0L, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1024)

/** The storage limits offered on the wheel */
internal fun quotaChoices(current: Long): List<Long> =
    (QUOTA_GIGABYTES.map { it * GIGABYTE } + current).distinct().sorted()

/** A size in the units people read */
internal fun sizeText(bytes: Long): String = when {
    bytes >= 1024 * GIGABYTE && bytes % (1024 * GIGABYTE) == 0L -> "${bytes / (1024 * GIGABYTE)} TB"
    bytes >= GIGABYTE -> "${trimmed(bytes.toDouble() / GIGABYTE)} GB"
    else -> "${trimmed(bytes.toDouble() / MEGABYTE)} MB"
}

private fun trimmed(value: Double): String =
    if (value % 1.0 == 0.0) value.toLong().toString() else String.format(java.util.Locale.ROOT, "%.1f", value)

/** The words for each refusal the agent reports */
@StringRes
internal fun refusalText(code: String): Int = when (code) {
    "not_installed" -> R.string.users_refusal_not_installed
    "not_supported" -> R.string.users_refusal_not_supported
    "invalid_login" -> R.string.users_refusal_invalid_login
    "invalid_role" -> R.string.users_refusal_invalid_role
    "invalid_email" -> R.string.users_refusal_invalid_email
    "invalid_name" -> R.string.users_refusal_invalid_name
    "invalid_quota" -> R.string.users_refusal_invalid_quota
    "empty_password" -> R.string.users_refusal_empty_password
    "invalid_password" -> R.string.users_refusal_invalid_password
    "cannot_remove_admin" -> R.string.users_refusal_cannot_remove_admin
    "unknown_user" -> R.string.users_refusal_unknown_user
    "service_timeout" -> R.string.users_refusal_service_timeout
    "service_down" -> R.string.users_refusal_service_down
    "needs_admin_token" -> R.string.users_refusal_needs_admin_token
    "admin_not_set_up" -> R.string.users_refusal_admin_not_set_up
    "admin_login_failed" -> R.string.users_refusal_admin_login_failed
    else -> R.string.users_refusal_service_error
}
