package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R

/** Resource ids for config file setting texts */
internal object AppSettingTextConfigC {
    @StringRes
    fun title(key: String): Int? = when (key) {
        "seafile_site_name" -> R.string.app_setting_seafile_site_name
        "seafile_language" -> R.string.app_setting_seafile_language
        "seafile_timezone" -> R.string.app_setting_seafile_timezone
        "seafile_enable_signup" -> R.string.app_setting_seafile_enable_signup
        "seafile_file_preview_mb" -> R.string.app_setting_seafile_file_preview_mb
        "seafile_share_link_expire_days" -> R.string.app_setting_seafile_share_link_expire_days
        "seafile_login_remember_days" -> R.string.app_setting_seafile_login_remember_days
        "psono_allow_registration" -> R.string.app_setting_psono_allow_registration
        "psono_allow_lost_password" -> R.string.app_setting_psono_allow_lost_password
        "psono_enforce_matching_email" -> R.string.app_setting_psono_enforce_matching_email
        "psono_registration_domains" -> R.string.app_setting_psono_registration_domains
        "psono_session_seconds" -> R.string.app_setting_psono_session_seconds
        "psono_user_search_by_email" -> R.string.app_setting_psono_user_search_by_email
        "searxng_instance_name" -> R.string.app_setting_searxng_instance_name
        "searxng_safe_search" -> R.string.app_setting_searxng_safe_search
        "searxng_autocomplete" -> R.string.app_setting_searxng_autocomplete
        "searxng_default_lang" -> R.string.app_setting_searxng_default_lang
        "searxng_image_proxy" -> R.string.app_setting_searxng_image_proxy
        "litellm_drop_params" -> R.string.app_setting_litellm_drop_params
        "litellm_request_timeout" -> R.string.app_setting_litellm_request_timeout
        "litellm_num_retries" -> R.string.app_setting_litellm_num_retries
        "litellm_json_logs" -> R.string.app_setting_litellm_json_logs
        "litellm_disable_spend_logs" -> R.string.app_setting_litellm_disable_spend_logs
        else -> null
    }

    @StringRes
    fun note(key: String): Int? = when (key) {
        "seafile_site_name" -> R.string.app_setting_seafile_site_name_note
        "seafile_language" -> R.string.app_setting_seafile_language_note
        "seafile_timezone" -> R.string.app_setting_seafile_timezone_note
        "seafile_enable_signup" -> R.string.app_setting_seafile_enable_signup_note
        "seafile_file_preview_mb" -> R.string.app_setting_seafile_file_preview_mb_note
        "seafile_share_link_expire_days" -> R.string.app_setting_seafile_share_link_expire_days_note
        "seafile_login_remember_days" -> R.string.app_setting_seafile_login_remember_days_note
        "psono_allow_registration" -> R.string.app_setting_psono_allow_registration_note
        "psono_allow_lost_password" -> R.string.app_setting_psono_allow_lost_password_note
        "psono_enforce_matching_email" -> R.string.app_setting_psono_enforce_matching_email_note
        "psono_registration_domains" -> R.string.app_setting_psono_registration_domains_note
        "psono_session_seconds" -> R.string.app_setting_psono_session_seconds_note
        "psono_user_search_by_email" -> R.string.app_setting_psono_user_search_by_email_note
        "searxng_instance_name" -> R.string.app_setting_searxng_instance_name_note
        "searxng_safe_search" -> R.string.app_setting_searxng_safe_search_note
        "searxng_autocomplete" -> R.string.app_setting_searxng_autocomplete_note
        "searxng_default_lang" -> R.string.app_setting_searxng_default_lang_note
        "searxng_image_proxy" -> R.string.app_setting_searxng_image_proxy_note
        "litellm_drop_params" -> R.string.app_setting_litellm_drop_params_note
        "litellm_request_timeout" -> R.string.app_setting_litellm_request_timeout_note
        "litellm_num_retries" -> R.string.app_setting_litellm_num_retries_note
        "litellm_json_logs" -> R.string.app_setting_litellm_json_logs_note
        "litellm_disable_spend_logs" -> R.string.app_setting_litellm_disable_spend_logs_note
        else -> null
    }
}
