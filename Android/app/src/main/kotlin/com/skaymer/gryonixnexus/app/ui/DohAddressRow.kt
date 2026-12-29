package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.AppSettingRegistry
import com.skaymer.gryonixnexus.catalog.isOnForKey
import com.skaymer.gryonixnexus.catalog.withValue
import com.skaymer.gryonixnexus.servercontrol.Deployment

/** The setting that turns DNS over HTTPS on, per filter */
private val DOH_SETTINGS = mapOf(ServiceID.ADGUARD_HOME to "adguard_doh", ServiceID.PIHOLE to "pihole_doh")

/** The secret DNS-over-HTTPS address, with copy and share */
@Composable
internal fun DohAddressRow(
    service: ManagedService,
    deployment: Deployment,
    fetch: suspend (Deployment, String) -> String?,
    persist: ((Deployment) -> Unit)?,
) {
    val key = DOH_SETTINGS[service.id] ?: return
    if (!deployment.usesAgent) return
    var address by remember(deployment.id) { mutableStateOf<String?>(null) }
    var loaded by remember(deployment.id) { mutableStateOf(false) }
    LaunchedEffect(deployment.serviceSettings) {
        address = runCatching { fetch(deployment, service.id.rawValue) }.getOrNull()
        loaded = true
        if (address != null) adoptServerDoh(deployment, key, persist)
    }
    if (!deployment.serviceSettings.isOnForKey(key) && address == null) return
    Column(Modifier.padding(horizontal = 16.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(stringResource(R.string.doh_address_title), fontSize = 15.sp, color = Gryonix.colors.label)
        val shown = address
        when {
            shown != null -> DohAddressActions(shown, deployment.name, service.id == ServiceID.ADGUARD_HOME)
            loaded -> Note(stringResource(R.string.doh_address_waiting))
            else -> Note("…")
        }
    }
}

@Composable
private fun DohAddressActions(base: String, serverName: String, namesDevices: Boolean) {
    val clipboard = LocalClipboardManager.current
    val context = LocalContext.current
    var deviceName by remember(base) { mutableStateOf("") }
    val address = if (namesDevices) DohClientId.url(base, deviceName) else base
    Text(address, fontSize = 12.sp, fontFamily = FontFamily.Monospace, color = Gryonix.colors.label)
    if (namesDevices) {
        OutlinedTextField(
            value = deviceName,
            onValueChange = { deviceName = it },
            label = { Text(stringResource(R.string.doh_device_name)) },
            singleLine = true,
        )
    }
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        TextButton(onClick = { clipboard.setText(AnnotatedString(address)) }) { Text(stringResource(R.string.doh_copy)) }
        TextButton(onClick = { shareText(context, address) }) { Text(stringResource(R.string.doh_share)) }
        TextButton(onClick = { shareDohProfile(context, address, serverName) }) {
            Text(stringResource(R.string.doh_share_profile))
        }
    }
    Note(stringResource(R.string.doh_android_hint))
    DohMethodsExplained()
}

/** What the device name in the address is for */
@Composable
private fun DohMethodsExplained() {
    Text(stringResource(R.string.doh_method_device), fontSize = 12.sp, color = Gryonix.colors.label)
    Note(stringResource(R.string.doh_method_device_text))
}

@Composable
private fun Note(text: String) {
    Text(text, fontSize = 12.sp, color = Gryonix.colors.secondaryLabel)
}

/** Marks DoH on locally when the server already serves it */
private fun adoptServerDoh(deployment: Deployment, key: String, persist: ((Deployment) -> Unit)?) {
    if (deployment.serviceSettings.isOnForKey(key)) return
    val setting = AppSettingRegistry.setting(key) ?: return
    persist?.invoke(deployment.copy(serviceSettings = deployment.serviceSettings.withValue(setting, "true")))
}
