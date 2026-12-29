package com.skaymer.gryonixnexus.app.ui

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Tune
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
import com.skaymer.gryonixnexus.catalog.ManagedService
import com.skaymer.gryonixnexus.catalog.ServiceAdmin
import com.skaymer.gryonixnexus.servercontrol.Deployment

@Composable
internal fun ServiceAdminRow(service: ManagedService, deployment: Deployment) {
    val context = LocalContext.current
    val url = remember(deployment, service.id) {
        val site = WebSites.of(setOf(service.id), deployment.serviceContext).firstOrNull()?.url
        ServiceAdmin.url(site, service.adminPath)
    } ?: return
    ValueRow(
        stringResource(R.string.service_admin_row), null,
        {
            try {
                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: ActivityNotFoundException) {
            }
        },
        leading = { Icon(Icons.Filled.Tune, null, tint = Gryonix.colors.accent, modifier = Modifier.size(22.dp)) },
    )
}
