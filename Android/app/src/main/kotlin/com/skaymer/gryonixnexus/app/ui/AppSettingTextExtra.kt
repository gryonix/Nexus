package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R

/** Resource ids for the title and note of env-only settings */
internal object AppSettingTextExtra {
    @StringRes
    fun title(key: String): Int? = when (key) {
        "ollama_keep_alive" -> R.string.app_setting_ollama_keep_alive
        "ollama_max_loaded_models" -> R.string.app_setting_ollama_max_loaded_models
        "ollama_num_parallel" -> R.string.app_setting_ollama_num_parallel
        "ollama_flash_attention" -> R.string.app_setting_ollama_flash_attention
        "n8n_timezone" -> R.string.app_setting_n8n_timezone
        "n8n_prune_executions" -> R.string.app_setting_n8n_prune_executions
        "n8n_prune_max_age" -> R.string.app_setting_n8n_prune_max_age
        "n8n_locale" -> R.string.app_setting_n8n_locale
        "immich_log_level" -> R.string.app_setting_immich_log_level
        "jellyfin_published_url" -> R.string.app_setting_jellyfin_published_url
        "photoprism_readonly" -> R.string.app_setting_photoprism_readonly
        "photoprism_disable_webdav" -> R.string.app_setting_photoprism_disable_webdav
        "photoprism_disable_settings" -> R.string.app_setting_photoprism_disable_settings
        "photoprism_detect_nsfw" -> R.string.app_setting_photoprism_detect_nsfw
        "photoprism_upload_nsfw" -> R.string.app_setting_photoprism_upload_nsfw
        "anythingllm_disable_telemetry" -> R.string.app_setting_anythingllm_disable_telemetry
        "passbolt_registration_public" -> R.string.wizard_open_registration
        else -> null
    }

    @StringRes
    fun note(key: String): Int? = when (key) {
        "ollama_keep_alive" -> R.string.app_setting_ollama_keep_alive_note
        "ollama_max_loaded_models" -> R.string.app_setting_ollama_max_loaded_models_note
        "ollama_num_parallel" -> R.string.app_setting_ollama_num_parallel_note
        "ollama_flash_attention" -> R.string.app_setting_ollama_flash_attention_note
        "n8n_timezone" -> R.string.app_setting_n8n_timezone_note
        "n8n_prune_executions" -> R.string.app_setting_n8n_prune_executions_note
        "n8n_prune_max_age" -> R.string.app_setting_n8n_prune_max_age_note
        "n8n_locale" -> R.string.app_setting_n8n_locale_note
        "passbolt_registration_public" -> R.string.app_setting_passbolt_registration_public_note
        "immich_log_level" -> R.string.app_setting_immich_log_level_note
        "jellyfin_published_url" -> R.string.app_setting_jellyfin_published_url_note
        "photoprism_readonly" -> R.string.app_setting_photoprism_readonly_note
        "photoprism_disable_webdav" -> R.string.app_setting_photoprism_disable_webdav_note
        "photoprism_disable_settings" -> R.string.app_setting_photoprism_disable_settings_note
        "photoprism_detect_nsfw" -> R.string.app_setting_photoprism_detect_nsfw_note
        "photoprism_upload_nsfw" -> R.string.app_setting_photoprism_upload_nsfw_note
        "anythingllm_disable_telemetry" -> R.string.app_setting_anythingllm_disable_telemetry_note
        else -> null
    }
}
