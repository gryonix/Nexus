package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.ApplyPendingBar
import com.skaymer.gryonixnexus.app.ui.design.ConfirmAlert
import com.skaymer.gryonixnexus.app.ui.design.FieldRow
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.MenuCheckItem
import com.skaymer.gryonixnexus.app.ui.design.MenuValueRow
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.catalog.AppSetting
import com.skaymer.gryonixnexus.catalog.AppSettingRegistry
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.catalog.isSecretSet
import com.skaymer.gryonixnexus.catalog.valueOf
import com.skaymer.gryonixnexus.catalog.withValue
import com.skaymer.gryonixnexus.servercontrol.Deployment

/** A service's app settings, drawn from the catalog, grouped */
@Composable
internal fun AppSettingRows(
    service: ManagedService,
    deployment: Deployment,
    reapply: (Deployment, ManagedService, Map<String, String>) -> Unit,
) {
    if (!deployment.usesAgent) return
    for (group in AppSetting.Group.entries) {
        val rows = AppSettingRegistry.settings(service.id).filter { it.group == group }
        if (rows.isEmpty()) continue
        val (restarting, live) = rows.partition { it.needsRestart }
        GroupLabel(stringResource(AppSettingText.groupTitle(group)))
        AppSettingRowList(live, service, deployment, reapply)
        AppSettingRowList(restarting, service, deployment, reapply)
        if (restarting.isNotEmpty()) {
            val note = if (group == AppSetting.Group.CONFIG_FILE) R.string.app_settings_config_file_note
            else R.string.app_settings_restart_note
            GroupLabel(stringResource(note))
        }
    }
}

@Composable
private fun AppSettingRowList(
    rows: List<AppSetting>,
    service: ManagedService,
    deployment: Deployment,
    reapply: (Deployment, ManagedService, Map<String, String>) -> Unit,
) {
    rows.forEach { setting ->
        AppSettingRow(setting, deployment) { value ->
            val changed = deployment.copy(serviceSettings = deployment.serviceSettings.withValue(setting, value))
            reapply(changed, service, secretOnce(setting, value))
        }
    }
}

/** The secret travels once, never in the profile */
private fun secretOnce(setting: AppSetting, value: String): Map<String, String> =
    if (setting.isSecret) mapOf(setting.key to value.ifEmpty { AppSetting.SECRET_CLEAR }) else emptyMap()

@Composable
private fun GroupLabel(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.bodySmall,
        color = Gryonix.colors.secondaryLabel,
        modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp),
    )
}

@Composable
private fun AppSettingRow(setting: AppSetting, deployment: Deployment, onApply: (String) -> Unit) {
    val current = deployment.serviceSettings.valueOf(setting)
    var pending by remember(deployment.id, setting.key) { mutableStateOf<String?>(null) }
    val request: (String) -> Unit = { value ->
        if (value != current) {
            if (setting.confirmationFor(value) != null) pending = value else onApply(value)
        }
    }
    when (val kind = setting.kind) {
        AppSetting.Kind.Toggle -> ToggleRow(
            title = stringResource(AppSettingText.title(setting.key)),
            checked = current == "true",
            onCheckedChange = { request(if (it) "true" else "false") },
            infoNote = stringResource(AppSettingText.note(setting.key)),
        )
        is AppSetting.Kind.Choices -> MenuValueRow(
            title = stringResource(AppSettingText.title(setting.key)),
            value = current,
        ) { close ->
            kind.choices.forEach { choice ->
                MenuCheckItem(choice.title, choice.value == current) { close(); request(choice.value) }
            }
        }
        is AppSetting.Kind.Number -> NumberSettingRow(setting, kind, current, request)
        is AppSetting.Kind.Text -> TextSettingRow(setting, kind, current, request)
        AppSetting.Kind.Secret -> SecretSettingRow(setting, deployment.serviceSettings.isSecretSet(setting), onApply)
    }
    pending?.let { value ->
        ConfirmAlert(
            title = stringResource(R.string.vaultwarden_signups_open_title),
            message = stringResource(R.string.app_setting_open_registration_message),
            confirm = stringResource(R.string.vaultwarden_signups_open),
            onConfirm = { pending = null; onApply(value) },
            onCancel = { pending = null },
        )
    }
}

@Composable
private fun NumberSettingRow(setting: AppSetting, kind: AppSetting.Kind.Number, current: String, request: (String) -> Unit) {
    var typed by remember(setting.key, current) { mutableStateOf(current) }
    val number = typed.toIntOrNull()
    FieldRow(
        label = "${stringResource(AppSettingText.title(setting.key))} (${kind.unit})",
        value = typed,
        onValueChange = { typed = it },
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
        infoNote = stringResource(AppSettingText.note(setting.key)),
    )
    ApplyPendingBar(
        visible = number != null && number in kind.range && typed != current,
        apply = stringResource(R.string.airplay_apply),
        cancel = stringResource(R.string.pending_changes_cancel),
        onApply = { request(typed) },
        onRevert = { typed = current },
    )
}

@Composable
private fun TextSettingRow(setting: AppSetting, kind: AppSetting.Kind.Text, current: String, request: (String) -> Unit) {
    var typed by remember(setting.key, current) { mutableStateOf(current) }
    FieldRow(
        label = stringResource(AppSettingText.title(setting.key)),
        value = typed,
        onValueChange = { typed = it },
        placeholder = kind.placeholder,
        keyboardOptions = KeyboardOptions(
            keyboardType = if (kind.validation == AppSetting.Validation.EMAIL) KeyboardType.Email else KeyboardType.Uri,
        ),
        infoNote = stringResource(AppSettingText.note(setting.key)),
    )
    ApplyPendingBar(
        visible = typed != current && kind.validation.accepts(typed),
        apply = stringResource(R.string.airplay_apply),
        cancel = stringResource(R.string.pending_changes_cancel),
        onApply = { request(typed) },
        onRevert = { typed = current },
    )
}

@Composable
private fun SecretSettingRow(setting: AppSetting, isSet: Boolean, onApply: (String) -> Unit) {
    var typed by remember(setting.key, isSet) { mutableStateOf("") }
    FieldRow(
        label = stringResource(AppSettingText.title(setting.key)),
        value = typed,
        onValueChange = { typed = it },
        placeholder = if (isSet) stringResource(R.string.app_setting_secret_set) else null,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
        visualTransformation = PasswordVisualTransformation(),
        infoNote = stringResource(AppSettingText.note(setting.key)),
    )
    ApplyPendingBar(
        visible = typed.isNotEmpty() && "'" !in typed,
        apply = stringResource(R.string.airplay_apply),
        cancel = stringResource(R.string.pending_changes_cancel),
        onApply = { onApply(typed); typed = "" },
        onRevert = { typed = "" },
    )
    if (isSet && typed.isEmpty()) {
        TextButton(onClick = { onApply("") }) { Text(stringResource(R.string.app_setting_secret_remove)) }
    }
}
