package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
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
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.ConfirmAlert
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.IOSSwitch
import com.skaymer.gryonixnexus.app.ui.design.RowLabel
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.recipe.AgentVersion
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.isPostQuantumSshOn
import gryonixnexusd.v1.PostQuantumState
import kotlinx.coroutines.launch

/** One channel and how it stands against quantum attack */
enum class PostQuantumChannel(
    @StringRes val title: Int,
    @StringRes val detail: Int,
    val isProtected: Boolean,
) {
    HTTPS(R.string.pq_https_title, R.string.pq_https_detail, true),
    WIREGUARD(R.string.pq_wireguard_title, R.string.pq_psk_detail, true),
    AMNEZIA_WG(R.string.pq_amneziawg_title, R.string.pq_psk_detail, true),
    SHADOWSOCKS(R.string.pq_shadowsocks_title, R.string.pq_shadowsocks_detail, true),
    OPENVPN(R.string.pq_openvpn_title, R.string.pq_openvpn_detail, true),
    REALITY(R.string.pq_reality_title, R.string.pq_reality_detail, false),
    REALITY_QUANTUM(R.string.pq_reality_title, R.string.pq_reality_detail_on, true),
    MESH(R.string.pq_mesh_title, R.string.pq_mesh_detail, false);

    companion object {
        /** One entry per channel that exists on the server */
        fun channels(services: Set<ServiceID>, realityOn: Boolean = false): List<PostQuantumChannel> = buildList {
            if (services.isNotEmpty()) add(HTTPS)
            if (ServiceID.WIREGUARD_VPN in services) add(WIREGUARD)
            if (ServiceID.AMNEZIA_WG in services) add(AMNEZIA_WG)
            if (ServiceID.SHADOWSOCKS in services) add(SHADOWSOCKS)
            if (ServiceID.OPEN_VPN in services) add(OPENVPN)
            if (ServiceID.XRAY_REALITY in services) add(if (realityOn) REALITY_QUANTUM else REALITY)
            if (ServiceID.HEADSCALE in services || ServiceID.TAILSCALE_NODE in services) add(MESH)
        }
    }
}

/** Quantum-safe SSH as one Security row */
@Composable
internal fun PostQuantumRow(deployment: Deployment, onToggle: (Boolean) -> Unit, onOpen: () -> Unit, showDivider: Boolean) {
    val on = deployment.isPostQuantumSshOn
    GroupedRow(
        onClick = onOpen,
        showDivider = showDivider,
        trailing = {
            if (!on) {
                Text(
                    stringResource(R.string.pq_off_for_ssh),
                    style = MaterialTheme.typography.bodySmall,
                    color = Gryonix.colors.warning,
                )
            }
            IOSSwitch(checked = on, onCheckedChange = onToggle, onColor = Gryonix.colors.success)
            com.skaymer.gryonixnexus.app.ui.design.DisclosureChevron()
        },
    ) { RowLabel(stringResource(R.string.pq_title), stringResource(R.string.pq_caption)) }
}

/** Quantum-safe channels on this server, and their switches */
@Composable
fun PostQuantumPage(
    deployment: Deployment,
    agentVersion: String?,
    onToggle: (Boolean) -> Unit,
    onRealityToggle: (Boolean) -> Unit,
    loadState: suspend () -> PostQuantumState? = { null },
    setState: suspend (String, Boolean) -> PostQuantumState? = { _, _ -> null },
) {
    var state by remember { mutableStateOf<PostQuantumState?>(null) }
    var loaded by remember { mutableStateOf(false) }
    var working by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    LaunchedEffect(deployment.id) {
        state = loadState()
        loaded = true
    }
    val switch: (String, Boolean) -> Unit = { channel, on ->
        scope.launch {
            working = true
            setState(channel, on)?.let { state = it }
            working = false
        }
    }
    val realityOn = deployment.serviceSettings.xrayRealityPostQuantum
    val channels = PostQuantumChannel.channels(deployment.services, realityOn)
    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(GroupedContentPadding),
        verticalArrangement = GroupedSpacing,
    ) {
        SshSection(deployment, onToggle)
        val stale = loaded && state == null
        if (deployment.services.isNotEmpty()) {
            SwitchSection(
                header = stringResource(R.string.pq_https_title),
                note = stringResource(if (stale) R.string.pq_update_agent else R.string.pq_https_footer),
                label = stringResource(R.string.pq_https_toggle),
                checked = state?.https ?: true,
                enabled = !working && state != null,
            ) { switch("https", it) }
        }
        if (ServiceID.XRAY_REALITY in deployment.services) RealitySection(agentVersion, realityOn, onRealityToggle)
        if (ServiceID.OPEN_VPN in deployment.services) {
            SwitchSection(
                header = stringResource(R.string.pq_openvpn_title),
                note = stringResource(if (stale) R.string.pq_update_agent else R.string.pq_openvpn_footer),
                label = stringResource(R.string.pq_openvpn_toggle),
                checked = state?.openvpn ?: true,
                enabled = !working && state?.openvpn_installed == true,
            ) { switch("openvpn", it) }
        }
        val alwaysOn = channels.filter { it in ALWAYS_ON }
        if (alwaysOn.isNotEmpty()) {
            LockedSection(alwaysOn, true, stringResource(R.string.pq_always_on), stringResource(R.string.pq_always_on_footer))
        }
        val notYet = channels.filter { it == PostQuantumChannel.MESH }
        if (notYet.isNotEmpty()) {
            LockedSection(notYet, false, stringResource(R.string.pq_not_yet), stringResource(R.string.pq_not_yet_footer))
        }
    }
}

private val ALWAYS_ON = setOf(PostQuantumChannel.WIREGUARD, PostQuantumChannel.AMNEZIA_WG, PostQuantumChannel.SHADOWSOCKS)

@Composable
private fun SshSection(deployment: Deployment, onToggle: (Boolean) -> Unit) {
    SwitchSection(
        header = stringResource(R.string.pq_ssh_header),
        note = stringResource(R.string.pq_ssh_footer),
        label = stringResource(R.string.pq_ssh_toggle),
        checked = deployment.isPostQuantumSshOn,
        enabled = true,
        onChange = onToggle,
    )
}

@Composable
private fun SwitchSection(
    header: String,
    note: String,
    label: String,
    checked: Boolean,
    enabled: Boolean,
    onChange: (Boolean) -> Unit,
) {
    GroupedSection(header = header, note = note) {
        GroupedRow(
            showDivider = false,
            trailing = {
                IOSSwitch(checked = checked, onCheckedChange = onChange, onColor = Gryonix.colors.success, enabled = enabled)
            },
        ) { RowLabel(label) }
    }
}

/** Channels whose state cannot change, shown as locked switches */
@Composable
private fun LockedSection(rows: List<PostQuantumChannel>, on: Boolean, header: String, note: String) {
    GroupedSection(header = header, note = note) {
        rows.forEachIndexed { index, channel ->
            GroupedRow(
                showDivider = index != rows.lastIndex,
                trailing = {
                    IOSSwitch(checked = on, onCheckedChange = null, onColor = Gryonix.colors.success, enabled = false)
                },
            ) { RowLabel(stringResource(channel.title), stringResource(channel.detail)) }
        }
    }
}

@Composable
private fun RealitySection(agentVersion: String?, realityOn: Boolean, onRealityToggle: (Boolean) -> Unit) {
    var asking by remember { mutableStateOf<Boolean?>(null) }
    val agentReady = AgentVersion.appliesRealityPostQuantum(agentVersion)
    SwitchSection(
        header = stringResource(R.string.pq_reality_title),
        note = stringResource(if (agentReady) R.string.pq_vless_footer else R.string.pq_vless_agent_old),
        label = stringResource(R.string.pq_vless_toggle),
        checked = realityOn,
        enabled = agentReady || realityOn,
    ) { asking = it }
    asking?.let { turningOn ->
        ConfirmAlert(
            title = stringResource(if (turningOn) R.string.pq_vless_on_title else R.string.pq_vless_off_title),
            message = stringResource(R.string.pq_vless_message),
            confirm = stringResource(if (turningOn) R.string.pq_vless_turn_on else R.string.pq_vless_turn_off),
            onConfirm = {
                asking = null
                onRealityToggle(turningOn)
            },
            onCancel = { asking = null },
        )
    }
}
