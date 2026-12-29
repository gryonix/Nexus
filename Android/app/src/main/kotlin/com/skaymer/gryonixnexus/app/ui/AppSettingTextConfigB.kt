package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R

/** Resource ids for the Headscale and Authelia config-file settings */
internal object AppSettingTextConfigB {
    @StringRes
    fun title(key: String): Int? = when (key) {
        "headscale_log_level", "authelia_log_level" -> R.string.app_setting_cfg_log_level
        "headscale_magic_dns" -> R.string.app_setting_headscale_magic_dns
        "headscale_node_expiry" -> R.string.app_setting_headscale_node_expiry
        "headscale_ephemeral_timeout" -> R.string.app_setting_headscale_ephemeral_timeout
        "headscale_ip_allocation" -> R.string.app_setting_headscale_ip_allocation
        "headscale_taildrop" -> R.string.app_setting_headscale_taildrop
        "authelia_theme" -> R.string.app_setting_authelia_theme
        "authelia_session_expiration" -> R.string.app_setting_authelia_session_expiration
        "authelia_session_inactivity" -> R.string.app_setting_authelia_session_inactivity
        "authelia_remember_me" -> R.string.app_setting_authelia_remember_me
        "authelia_max_retries" -> R.string.app_setting_authelia_max_retries
        "authelia_ban_time" -> R.string.app_setting_authelia_ban_time
        else -> null
    }

    @StringRes
    fun note(key: String): Int? = when (key) {
        "headscale_log_level" -> R.string.app_setting_headscale_log_level_note
        "authelia_log_level" -> R.string.app_setting_authelia_log_level_note
        "headscale_magic_dns" -> R.string.app_setting_headscale_magic_dns_note
        "headscale_node_expiry" -> R.string.app_setting_headscale_node_expiry_note
        "headscale_ephemeral_timeout" -> R.string.app_setting_headscale_ephemeral_timeout_note
        "headscale_ip_allocation" -> R.string.app_setting_headscale_ip_allocation_note
        "headscale_taildrop" -> R.string.app_setting_headscale_taildrop_note
        "authelia_theme" -> R.string.app_setting_authelia_theme_note
        "authelia_session_expiration" -> R.string.app_setting_authelia_session_expiration_note
        "authelia_session_inactivity" -> R.string.app_setting_authelia_session_inactivity_note
        "authelia_remember_me" -> R.string.app_setting_authelia_remember_me_note
        "authelia_max_retries" -> R.string.app_setting_authelia_max_retries_note
        "authelia_ban_time" -> R.string.app_setting_authelia_ban_time_note
        else -> null
    }
}
