package com.skaymer.gryonixnexus.app.ui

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
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.GryonixApplication
import com.skaymer.gryonixnexus.app.servers.CertificateDownloads
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.GroupedContentPadding
import com.skaymer.gryonixnexus.app.ui.design.GroupedSection
import com.skaymer.gryonixnexus.app.ui.design.GroupedSpacing
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.ValueRow
import com.skaymer.gryonixnexus.servercontrol.InternalCertificate
import kotlinx.coroutines.launch

/** One server's home-sites root */
private data class HomeRoot(val id: String, val name: String, val pem: String)

/** The one certificate behind the home sites of every server */
@Composable
fun HomeSitesCertificatePage() {
    val context = LocalContext.current
    val app = context.applicationContext as? GryonixApplication
    var checking by remember { mutableStateOf(true) }
    var shared by remember { mutableStateOf<HomeRoot?>(null) }
    var own by remember { mutableStateOf<List<HomeRoot>>(emptyList()) }
    val notes = remember { mutableStateMapOf<String, String>() }
    val scope = rememberCoroutineScope()
    LaunchedEffect(Unit) {
        val roots = app?.fleet?.deployments?.value.orEmpty().filter { it.usesAgent }.mapNotNull { deployment ->
            runCatching { app?.homeSitesRootCA(deployment) }.getOrNull()
                ?.takeIf { InternalCertificate.isPem(it) }
                ?.let { HomeRoot(deployment.id, deployment.name, it) }
        }
        val mine = app?.sharedHomeSitesRootPEM()
        shared = roots.firstOrNull { it.pem == mine }
        own = roots.filter { it.pem != mine }
        checking = false
    }
    val installNote = stringResource(R.string.home_only_trust_cert_android)
    val trustedNote = stringResource(R.string.home_only_shared_cert_trusted)
    val noCert = stringResource(R.string.home_only_no_cert)
    val trust: (HomeRoot, String) -> Unit = { root, label ->
        scope.launch {
            notes[root.id] = when {
                DeviceTrust.trusts(root.pem) -> trustedNote
                CertificateDownloads.save(context, InternalCertificate.fileName(label), root.pem) -> {
                    CertificateDownloads.openInstallSettings(context)
                    installNote
                }
                else -> noCert
            }
        }
    }
    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(GroupedContentPadding),
        verticalArrangement = GroupedSpacing,
    ) {
        GroupedSection(note = stringResource(R.string.hs_footer)) {
            val status = when {
                checking -> R.string.hs_checking
                shared == null -> if (own.isEmpty()) R.string.hs_none else R.string.hs_not_shared
                DeviceTrust.trusts(shared!!.pem) -> R.string.hs_trusted
                else -> R.string.hs_not_trusted
            }
            ValueRow(stringResource(R.string.hs_this_device), stringResource(status), onClick = null, showDivider = shared != null)
            shared?.let { root ->
                ActionRow(stringResource(R.string.hs_trust), onClick = { trust(root, DeviceTrust.label(root.pem, root.name)) }, showDivider = false)
                notes[root.id]?.let { Note(it) }
            }
        }
        if (own.isNotEmpty()) {
            GroupedSection(header = stringResource(R.string.hs_own_header), note = stringResource(R.string.hs_own_footer)) {
                own.forEachIndexed { index, root ->
                    ActionRow(root.name, onClick = { trust(root, root.name) }, showDivider = index != own.lastIndex)
                    notes[root.id]?.let { Note(it) }
                }
            }
        }
    }
}

@Composable
private fun Note(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.bodySmall,
        color = Gryonix.colors.secondaryLabel,
        modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp),
    )
}
