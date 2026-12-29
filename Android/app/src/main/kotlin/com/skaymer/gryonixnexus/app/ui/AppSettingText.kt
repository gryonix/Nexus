package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.catalog.AppSetting

/** Resource ids for each setting's title and note, by key */
internal object AppSettingText {
    @StringRes
    fun groupTitle(group: AppSetting.Group): Int = when (group) {
        AppSetting.Group.ACCESS -> R.string.app_settings_access
        AppSetting.Group.PARAMETERS -> R.string.app_settings_parameters
        AppSetting.Group.MAIL -> R.string.app_settings_mail
        AppSetting.Group.CONFIG_FILE -> R.string.app_settings_config_file
    }

    @StringRes
    fun title(key: String): Int = when (key) {
        "vaultwarden_allow_signups", "forgejo_open_registration", "open_webui_allow_signups",
        "gitlab_open_registration" -> R.string.wizard_open_registration
        "open_webui_default_role" -> R.string.app_setting_webui_role
        "crafty_timezone" -> R.string.app_setting_crafty_timezone
        "vaultwarden_invitations_allowed" -> R.string.app_setting_invitations
        "forgejo_require_signin" -> R.string.app_setting_require_signin
        "nextcloud_upload_limit" -> R.string.app_setting_upload_limit
        "nextcloud_memory_limit" -> R.string.app_setting_memory_limit
        "pihole_dnssec" -> R.string.app_setting_pihole_dnssec
        "pihole_privacy_level" -> R.string.app_setting_pihole_privacy
        "pihole_query_logging" -> R.string.app_setting_pihole_logging
        "pihole_doh", "adguard_doh" -> R.string.app_setting_doh
        "nextcloud_default_phone_region" -> R.string.app_setting_nc_phone_region
        "nextcloud_maintenance_window_start" -> R.string.app_setting_nc_maintenance
        "nextcloud_default_language" -> R.string.app_setting_nc_language
        "nextcloud_default_timezone" -> R.string.app_setting_nc_timezone
        "open_webui_community_sharing" -> R.string.app_setting_webui_sharing
        "open_webui_message_rating" -> R.string.app_setting_webui_rating
        "open_webui_api_keys" -> R.string.app_setting_webui_api_keys
        "open_webui_folders" -> R.string.app_setting_webui_folders
        "open_webui_memories" -> R.string.app_setting_webui_memories
        "open_webui_channels" -> R.string.app_setting_webui_channels
        "gitlab_default_projects_limit" -> R.string.app_setting_gitlab_limit
        "gitlab_require_admin_approval" -> R.string.app_setting_gitlab_approval
        "gitlab_email_confirmation" -> R.string.app_setting_gitlab_confirm
        "gitlab_gravatar" -> R.string.app_setting_gitlab_gravatar
        "adguard_safe_browsing" -> R.string.app_setting_adguard_safe_browsing
        "adguard_parental_control" -> R.string.app_setting_adguard_parental
        "adguard_safe_search" -> R.string.app_setting_adguard_safe_search
        "adguard_query_log" -> R.string.app_setting_adguard_query_log
        "adguard_home_dns" -> R.string.app_setting_adguard_home_dns
        "jellyfin_quick_connect" -> R.string.app_setting_jellyfin_quick_connect
        else -> AppSettingTextExtra.title(key) ?: AppSettingTextConfigA.title(key) ?: AppSettingTextConfigB.title(key) ?: AppSettingTextConfigC.title(key) ?: gameTitle(key) ?: mailTitle(key) ?: error("no title for $key")
    }

    @StringRes
    fun note(key: String): Int = when (key) {
        "vaultwarden_allow_signups" -> R.string.vaultwarden_signups_note
        "vaultwarden_invitations_allowed" -> R.string.app_setting_invitations_note
        "forgejo_open_registration" -> R.string.app_setting_forgejo_registration_note
        "open_webui_allow_signups" -> R.string.app_setting_webui_registration_note
        "open_webui_default_role" -> R.string.app_setting_webui_role_note
        "gitlab_open_registration" -> R.string.app_setting_gitlab_registration_note
        "crafty_timezone" -> R.string.app_setting_crafty_timezone_note
        "forgejo_require_signin" -> R.string.app_setting_require_signin_note
        "nextcloud_upload_limit" -> R.string.app_setting_upload_limit_note
        "nextcloud_memory_limit" -> R.string.app_setting_memory_limit_note
        "pihole_dnssec" -> R.string.app_setting_pihole_dnssec_note
        "pihole_privacy_level" -> R.string.app_setting_pihole_privacy_note
        "pihole_query_logging" -> R.string.app_setting_pihole_logging_note
        "pihole_doh", "adguard_doh" -> R.string.app_setting_doh_note
        "nextcloud_default_phone_region" -> R.string.app_setting_nc_phone_region_note
        "nextcloud_maintenance_window_start" -> R.string.app_setting_nc_maintenance_note
        "nextcloud_default_language" -> R.string.app_setting_nc_language_note
        "nextcloud_default_timezone" -> R.string.app_setting_nc_timezone_note
        "open_webui_community_sharing" -> R.string.app_setting_webui_sharing_note
        "open_webui_message_rating" -> R.string.app_setting_webui_rating_note
        "open_webui_api_keys" -> R.string.app_setting_webui_api_keys_note
        "open_webui_folders" -> R.string.app_setting_webui_folders_note
        "open_webui_memories" -> R.string.app_setting_webui_memories_note
        "open_webui_channels" -> R.string.app_setting_webui_channels_note
        "gitlab_default_projects_limit" -> R.string.app_setting_gitlab_limit_note
        "gitlab_require_admin_approval" -> R.string.app_setting_gitlab_approval_note
        "gitlab_email_confirmation" -> R.string.app_setting_gitlab_confirm_note
        "gitlab_gravatar" -> R.string.app_setting_gitlab_gravatar_note
        "adguard_safe_browsing" -> R.string.app_setting_adguard_safe_browsing_note
        "adguard_parental_control" -> R.string.app_setting_adguard_parental_note
        "adguard_safe_search" -> R.string.app_setting_adguard_safe_search_note
        "adguard_query_log" -> R.string.app_setting_adguard_query_log_note
        "adguard_home_dns" -> R.string.app_setting_adguard_home_dns_note
        "jellyfin_quick_connect" -> R.string.app_setting_jellyfin_quick_connect_note
        else -> AppSettingTextExtra.note(key) ?: AppSettingTextConfigA.note(key) ?: AppSettingTextConfigB.note(key) ?: AppSettingTextConfigC.note(key) ?: gameNote(key) ?: mailNote(key) ?: error("no note for $key")
    }

    @StringRes
    private fun gameTitle(key: String): Int? = when (key) {
        "minecraft_java_difficulty" -> R.string.app_setting_minecraft_java_difficulty
        "minecraft_java_gamemode" -> R.string.app_setting_minecraft_java_gamemode
        "minecraft_java_max_players" -> R.string.app_setting_minecraft_java_max_players
        "minecraft_java_online_mode" -> R.string.app_setting_minecraft_java_online_mode
        "minecraft_java_enable_whitelist" -> R.string.app_setting_minecraft_java_enable_whitelist
        "minecraft_java_pvp" -> R.string.app_setting_minecraft_java_pvp
        "minecraft_java_motd" -> R.string.app_setting_minecraft_java_motd
        "minecraft_java_view_distance" -> R.string.app_setting_minecraft_java_view_distance
        "minecraft_bedrock_difficulty" -> R.string.app_setting_minecraft_bedrock_difficulty
        "minecraft_bedrock_gamemode" -> R.string.app_setting_minecraft_bedrock_gamemode
        "minecraft_bedrock_max_players" -> R.string.app_setting_minecraft_bedrock_max_players
        "minecraft_bedrock_allow_cheats" -> R.string.app_setting_minecraft_bedrock_allow_cheats
        "minecraft_bedrock_online_mode" -> R.string.app_setting_minecraft_bedrock_online_mode
        "minecraft_bedrock_server_name" -> R.string.app_setting_minecraft_bedrock_server_name
        "vaultwarden_signups_domains" -> R.string.app_setting_vaultwarden_signups_domains
        "vaultwarden_show_password_hint" -> R.string.app_setting_vaultwarden_show_password_hint
        "vaultwarden_org_creation" -> R.string.app_setting_vaultwarden_org_creation
        "forgejo_disable_gravatar" -> R.string.app_setting_forgejo_disable_gravatar
        "forgejo_keep_email_private" -> R.string.app_setting_forgejo_keep_email_private
        "forgejo_push_to_create" -> R.string.app_setting_forgejo_push_to_create
        "nextcloud_body_limit" -> R.string.app_setting_nextcloud_body_limit
        else -> null
    }

    @StringRes
    private fun gameNote(key: String): Int? = when (key) {
        "minecraft_java_difficulty" -> R.string.app_setting_minecraft_java_difficulty_note
        "minecraft_java_gamemode" -> R.string.app_setting_minecraft_java_gamemode_note
        "minecraft_java_max_players" -> R.string.app_setting_minecraft_java_max_players_note
        "minecraft_java_online_mode" -> R.string.app_setting_minecraft_java_online_mode_note
        "minecraft_java_enable_whitelist" -> R.string.app_setting_minecraft_java_enable_whitelist_note
        "minecraft_java_pvp" -> R.string.app_setting_minecraft_java_pvp_note
        "minecraft_java_motd" -> R.string.app_setting_minecraft_java_motd_note
        "minecraft_java_view_distance" -> R.string.app_setting_minecraft_java_view_distance_note
        "minecraft_bedrock_difficulty" -> R.string.app_setting_minecraft_bedrock_difficulty_note
        "minecraft_bedrock_gamemode" -> R.string.app_setting_minecraft_bedrock_gamemode_note
        "minecraft_bedrock_max_players" -> R.string.app_setting_minecraft_bedrock_max_players_note
        "minecraft_bedrock_allow_cheats" -> R.string.app_setting_minecraft_bedrock_allow_cheats_note
        "minecraft_bedrock_online_mode" -> R.string.app_setting_minecraft_bedrock_online_mode_note
        "minecraft_bedrock_server_name" -> R.string.app_setting_minecraft_bedrock_server_name_note
        "vaultwarden_signups_domains" -> R.string.app_setting_vaultwarden_signups_domains_note
        "vaultwarden_show_password_hint" -> R.string.app_setting_vaultwarden_show_password_hint_note
        "vaultwarden_org_creation" -> R.string.app_setting_vaultwarden_org_creation_note
        "forgejo_disable_gravatar" -> R.string.app_setting_forgejo_disable_gravatar_note
        "forgejo_keep_email_private" -> R.string.app_setting_forgejo_keep_email_private_note
        "forgejo_push_to_create" -> R.string.app_setting_forgejo_push_to_create_note
        "nextcloud_body_limit" -> R.string.app_setting_nextcloud_body_limit_note
        else -> null
    }

    @StringRes
    private fun mailTitle(key: String): Int? = when (key.substringAfter("_smtp_", "")) {
        "host" -> R.string.app_setting_smtp_host
        "port" -> R.string.app_setting_smtp_port
        "security" -> R.string.app_setting_smtp_security
        "username" -> R.string.app_setting_smtp_username
        "password" -> R.string.app_setting_smtp_password
        "from" -> R.string.app_setting_smtp_from
        else -> null
    }

    @StringRes
    private fun mailNote(key: String): Int? = when (key.substringAfter("_smtp_", "")) {
        "host" -> R.string.app_setting_smtp_host_note
        "port" -> R.string.app_setting_smtp_port_note
        "security" -> R.string.app_setting_smtp_security_note
        "username" -> R.string.app_setting_smtp_username_note
        "password" -> R.string.app_setting_smtp_password_note
        "from" -> R.string.app_setting_smtp_from_note
        else -> null
    }
}
