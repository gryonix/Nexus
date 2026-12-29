package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.catalog.DeploymentScope
import com.skaymer.gryonixnexus.catalog.ServiceCategory
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.ServiceRegistry

/** What sets a service apart within its section */
data class ServiceComparison(
    val id: ServiceID,
    /** Short: which apps people use it with */
    @StringRes val apps: Int,
    /** One sentence: when to pick it */
    @StringRes val bestFor: Int,
) {
    companion object {
        /** Every service a section offers, in catalog order */
        fun entries(category: ServiceCategory, scope: DeploymentScope, selected: Set<ServiceID>): List<ServiceComparison> =
            ServiceRegistry.services(category, scope, selected).mapNotNull { byID[it.id] }

        private val byID: Map<ServiceID, ServiceComparison> by lazy { all.associateBy { it.id } }

        private val all = listOf(
        ServiceComparison(ServiceID.MAILCOW, R.string.cmp_apps_any_mail_app_webmail, R.string.cmp_best_mailcow),
        ServiceComparison(ServiceID.MAILU, R.string.cmp_apps_any_mail_app_webmail, R.string.cmp_best_mailu),
        ServiceComparison(ServiceID.DOCKER_MAILSERVER, R.string.cmp_apps_any_mail_app, R.string.cmp_best_docker_mailserver),
        ServiceComparison(ServiceID.STALWART, R.string.cmp_apps_any_mail_app, R.string.cmp_best_stalwart),
        ServiceComparison(ServiceID.VAULTWARDEN, R.string.cmp_apps_bitwarden_apps, R.string.cmp_best_vaultwarden),
        ServiceComparison(ServiceID.PSONO, R.string.cmp_apps_own_apps_extensions, R.string.cmp_best_psono),
        ServiceComparison(ServiceID.PASSBOLT, R.string.cmp_apps_own_apps_extensions, R.string.cmp_best_passbolt),
        ServiceComparison(ServiceID.NEXTCLOUD, R.string.cmp_apps_desktop_and_phone, R.string.cmp_best_nextcloud),
        ServiceComparison(ServiceID.SEAFILE, R.string.cmp_apps_desktop_and_phone, R.string.cmp_best_seafile),
        ServiceComparison(ServiceID.IMMICH, R.string.cmp_apps_phone_apps, R.string.cmp_best_immich),
        ServiceComparison(ServiceID.PHOTOPRISM, R.string.cmp_apps_browser, R.string.cmp_best_photoprism),
        ServiceComparison(ServiceID.JELLYFIN, R.string.cmp_apps_tv_phone_browser, R.string.cmp_best_jellyfin),
        ServiceComparison(ServiceID.FORGEJO, R.string.cmp_apps_browser_any_git_app, R.string.cmp_best_forgejo),
        ServiceComparison(ServiceID.GITLAB, R.string.cmp_apps_browser_any_git_app, R.string.cmp_best_gitlab),
        ServiceComparison(ServiceID.ADGUARD_HOME, R.string.cmp_apps_any_device, R.string.cmp_best_adguard_home),
        ServiceComparison(ServiceID.PIHOLE, R.string.cmp_apps_devices_at_home, R.string.cmp_best_pihole),
        ServiceComparison(ServiceID.HEADSCALE, R.string.cmp_apps_tailscale_apps, R.string.cmp_best_headscale),
        ServiceComparison(ServiceID.TAILSCALE_NODE, R.string.cmp_apps_tailscale_apps, R.string.cmp_best_tailscale_node),
        ServiceComparison(ServiceID.CLOUDFLARED, R.string.cmp_apps_any_browser, R.string.cmp_best_cloudflared),
        ServiceComparison(ServiceID.AUTHELIA, R.string.cmp_apps_any_browser, R.string.cmp_best_authelia),
        ServiceComparison(ServiceID.HOMEPAGE, R.string.cmp_apps_any_browser, R.string.cmp_best_homepage),
        ServiceComparison(ServiceID.MINECRAFT_JAVA, R.string.cmp_apps_minecraft_on_pc_and_mac, R.string.cmp_best_minecraft_java),
        ServiceComparison(ServiceID.MINECRAFT_BEDROCK, R.string.cmp_apps_phones_consoles_windows, R.string.cmp_best_minecraft_bedrock),
        ServiceComparison(ServiceID.OPEN_WEB_UI, R.string.cmp_apps_browser, R.string.cmp_best_open_web_u_i),
        ServiceComparison(ServiceID.OLLAMA, R.string.cmp_apps_none_an_engine, R.string.cmp_best_ollama),
        ServiceComparison(ServiceID.ANYTHING_LLM, R.string.cmp_apps_browser_desktop, R.string.cmp_best_anything_l_l_m),
        ServiceComparison(ServiceID.LITE_LLM, R.string.cmp_apps_none_an_api, R.string.cmp_best_lite_l_l_m),
        ServiceComparison(ServiceID.QDRANT, R.string.cmp_apps_none_a_database, R.string.cmp_best_qdrant),
        ServiceComparison(ServiceID.SEARXNG, R.string.cmp_apps_browser, R.string.cmp_best_searxng),
        ServiceComparison(ServiceID.OPENCLAW, R.string.cmp_apps_your_messengers, R.string.cmp_best_openclaw),
        ServiceComparison(ServiceID.N8N, R.string.cmp_apps_browser, R.string.cmp_best_n8n),
        ServiceComparison(ServiceID.HOME_ASSISTANT, R.string.cmp_apps_phone_apps_browser, R.string.cmp_best_home_assistant),
        ServiceComparison(ServiceID.MOSQUITTO, R.string.cmp_apps_none_for_devices, R.string.cmp_best_mosquitto),
        ServiceComparison(ServiceID.ZIGBEE2MQTT, R.string.cmp_apps_none_for_devices, R.string.cmp_best_zigbee2_m_q_t_t),
        ServiceComparison(ServiceID.SHAIRPORT_SYNC, R.string.cmp_apps_iphone_ipad_mac, R.string.cmp_best_shairport_sync),
        ServiceComparison(ServiceID.UXPLAY, R.string.cmp_apps_iphone_ipad_mac, R.string.cmp_best_uxplay),
        ServiceComparison(ServiceID.ODIO, R.string.cmp_apps_any_phone_browser, R.string.cmp_best_odio),
        ServiceComparison(ServiceID.SNAPSERVER, R.string.cmp_apps_snapcast_speakers, R.string.cmp_best_snapserver),
        ServiceComparison(ServiceID.SNAPCLIENT, R.string.cmp_apps_, R.string.cmp_best_snapclient),
        ServiceComparison(ServiceID.UPMPDCLI, R.string.cmp_apps_android_dlna_apps, R.string.cmp_best_upmpdcli),
        ServiceComparison(ServiceID.BLUEALSA, R.string.cmp_apps_any_phone, R.string.cmp_best_bluealsa),
        ServiceComparison(ServiceID.RASPOTIFY, R.string.cmp_apps_spotify_app, R.string.cmp_best_raspotify),
        ServiceComparison(ServiceID.MYMPD, R.string.cmp_apps_browser, R.string.cmp_best_mympd),
        )
    }
}
