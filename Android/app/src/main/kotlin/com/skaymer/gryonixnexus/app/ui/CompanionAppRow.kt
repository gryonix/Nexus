package com.skaymer.gryonixnexus.app.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.NorthEast
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.servers.WebSites
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.ValueRow
import com.skaymer.gryonixnexus.catalog.CompanionLauncher
import com.skaymer.gryonixnexus.catalog.CompanionTarget
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.servercontrol.Deployment

@Composable
internal fun CompanionAppRow(service: ManagedService, deployment: Deployment) {
    val context = LocalContext.current
    val webUrl = remember(deployment, service.id) {
        WebSites.of(setOf(service.id), deployment.serviceContext).firstOrNull()?.url
    }
    val target = remember(service.id, webUrl) {
        CompanionLauncher.androidTarget(
            service.companionApps.firstOrNull(),
            { context.packageManager.getLaunchIntentForPackage(it) != null },
            webUrl,
        )
    } ?: return
    val name = service.companionApps.firstOrNull()?.name ?: service.displayName
    val title = when (target) {
        is CompanionTarget.App -> stringResource(R.string.companion_open_app, name)
        is CompanionTarget.Store -> stringResource(R.string.companion_install_app, name)
        is CompanionTarget.Web -> stringResource(R.string.companion_open_website)
    }
    ValueRow(
        title, null, { launch(context, target) },
        leading = { Icon(Icons.Filled.NorthEast, null, tint = Gryonix.colors.accent, modifier = Modifier.size(22.dp)) },
    )
}

private fun launch(context: Context, target: CompanionTarget) {
    when (target) {
        is CompanionTarget.App -> context.packageManager.getLaunchIntentForPackage(target.packageName)?.let { start(context, it) }
        is CompanionTarget.Store -> openStore(context, target)
        is CompanionTarget.Web -> start(context, Intent(Intent.ACTION_VIEW, Uri.parse(target.url)))
    }
}

private fun openStore(context: Context, target: CompanionTarget.Store) {
    val market = target.app.marketUrl?.let { Intent(Intent.ACTION_VIEW, Uri.parse(it)) }
    if (market != null && start(context, market)) return
    target.app.playStoreUrl?.let { start(context, Intent(Intent.ACTION_VIEW, Uri.parse(it))) }
}

private fun start(context: Context, intent: Intent): Boolean =
    try {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: ActivityNotFoundException) {
        false
    }
