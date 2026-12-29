package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.catalog.DeploymentScope
import com.skaymer.gryonixnexus.catalog.ServiceCategory
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.ServiceRegistry

/** A section's services side by side */
@Composable
fun ColumnScope.ServiceComparisonTable(
    category: ServiceCategory,
    scope: DeploymentScope = DeploymentScope.PUBLIC_INTERNET,
    selected: Set<ServiceID> = emptySet(),
) {
    categorySummary(category)?.let {
        Text(it, style = MaterialTheme.typography.bodyMedium, color = Gryonix.colors.label,
            modifier = Modifier.padding(bottom = 14.dp))
    }
    if (category == ServiceCategory.VPN) {
        VPNComparison()
        return
    }
    val entries = ServiceComparison.entries(category, scope, selected)
    if (entries.isEmpty()) return
    HeaderRow(listOf(R.string.cmp_service, R.string.cmp_memory, R.string.cmp_disk, R.string.cmp_apps))
    entries.forEach { entry -> EntryRows(entry) }
}

@Composable
private fun EntryRows(entry: ServiceComparison) {
    val service = ServiceRegistry.service(entry.id)
    HorizontalDivider(Modifier.padding(vertical = 6.dp), color = Gryonix.colors.separator)
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Cell(service?.displayName ?: entry.id.rawValue, 1.3f, bold = true)
        Cell(service?.resources?.memoryMB?.let(::memoryText) ?: "—", 0.8f)
        Cell(service?.resources?.diskGB?.let { "$it GB" } ?: "—", 0.6f)
        Cell(stringResource(entry.apps), 1.3f)
    }
    Text(
        stringResource(entry.bestFor),
        style = MaterialTheme.typography.bodySmall,
        color = Gryonix.colors.secondaryLabel,
        modifier = Modifier.padding(top = 4.dp),
    )
}

@Composable
private fun HeaderRow(titles: List<Int>) {
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        titles.zip(listOf(1.3f, 0.8f, 0.6f, 1.3f)).forEach { (title, weight) ->
            Text(stringResource(title), style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.SemiBold,
                color = Gryonix.colors.secondaryLabel, modifier = Modifier.weight(weight))
        }
    }
}

@Composable
private fun RowScope.Cell(text: String, weight: Float, bold: Boolean = false) {
    Text(
        text,
        style = MaterialTheme.typography.bodyMedium,
        fontWeight = if (bold) FontWeight.SemiBold else FontWeight.Normal,
        color = Gryonix.colors.label,
        modifier = Modifier.weight(weight),
    )
}

/** The VPN protocols by speed, stealth and ease of use */
@Composable
private fun VPNComparison() {
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        listOf(R.string.vpn_pick_protocol, R.string.vpn_info_speed, R.string.vpn_info_stealth, R.string.vpn_info_ease)
            .forEach {
                Text(stringResource(it), style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.SemiBold,
                    color = Gryonix.colors.secondaryLabel, maxLines = 1, modifier = Modifier.weight(1f))
            }
    }
    VPNProtocolInfo.all.forEach { info ->
        HorizontalDivider(Modifier.padding(vertical = 6.dp), color = Gryonix.colors.separator)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Cell(ServiceRegistry.service(info.serviceID)?.displayName ?: info.serviceID.rawValue, 1f, bold = true)
            listOf(info.speed, info.stealth, info.simplicity).forEach {
                Column(Modifier.weight(1f)) { Dots(it) }
            }
        }
    }
}

/** Memory as people read it */
fun memoryText(megabytes: Int): String =
    if (megabytes >= 1024) "${Math.ceil(megabytes / 1024.0).toInt()} GB" else "$megabytes MB"

/** The section's one-line description, translated */
@Composable
private fun categorySummary(category: ServiceCategory): String? {
    val id = when (category.id) {
        "mail" -> R.string.category_summary_mail
        "passwords" -> R.string.category_summary_passwords
        "secrets" -> R.string.category_summary_secrets
        "files" -> R.string.category_summary_files
        "photos" -> R.string.category_summary_photos
        "media" -> R.string.category_summary_media
        "code" -> R.string.category_summary_code
        "network" -> R.string.category_summary_network
        "vpn" -> R.string.category_summary_vpn
        "mesh" -> R.string.category_summary_mesh
        "remote-access" -> R.string.category_summary_remote_access
        "dashboard" -> R.string.category_summary_dashboard
        "sso" -> R.string.category_summary_sso
        "games" -> R.string.category_summary_games
        "ai" -> R.string.category_summary_ai
        "automation" -> R.string.category_summary_automation
        "smart-home" -> R.string.category_summary_smart_home
        "audio" -> R.string.category_summary_audio
        else -> return null
    }
    return stringResource(id)
}
