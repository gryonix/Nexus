package com.skaymer.gryonixnexus.catalog

object AppSettingEnvLines {
    private fun line(name: String, value: String) = "\n      $name: \"$value\""

    private fun changed(settings: ServiceSettings, key: String, name: String): String =
        if (settings.isChanged(key)) line(name, settings.valueForKey(key)) else ""

    private fun whenOn(settings: ServiceSettings, key: String, name: String, shown: String): String =
        if (settings.isOnForKey(key)) line(name, shown) else ""

    fun ollama(settings: ServiceSettings): String =
        changed(settings, "ollama_keep_alive", "OLLAMA_KEEP_ALIVE") +
            changed(settings, "ollama_max_loaded_models", "OLLAMA_MAX_LOADED_MODELS") +
            changed(settings, "ollama_num_parallel", "OLLAMA_NUM_PARALLEL") +
            whenOn(settings, "ollama_flash_attention", "OLLAMA_FLASH_ATTENTION", "1")

    fun n8nTimezone(settings: ServiceSettings): String = settings.valueForKey("n8n_timezone")

    fun n8n(settings: ServiceSettings): String {
        val prune = if (settings.isOnForKey("n8n_prune_executions")) "" else line("EXECUTIONS_DATA_PRUNE", "false")
        return prune + changed(settings, "n8n_prune_max_age", "EXECUTIONS_DATA_MAX_AGE") +
            changed(settings, "n8n_locale", "N8N_DEFAULT_LOCALE")
    }

    fun passbolt(settings: ServiceSettings): String =
        whenOn(settings, "passbolt_registration_public", "PASSBOLT_REGISTRATION_PUBLIC", "true")

    fun photoprism(settings: ServiceSettings): String = listOf(
        "photoprism_readonly" to "PHOTOPRISM_READONLY",
        "photoprism_disable_webdav" to "PHOTOPRISM_DISABLE_WEBDAV",
        "photoprism_disable_settings" to "PHOTOPRISM_DISABLE_SETTINGS",
        "photoprism_detect_nsfw" to "PHOTOPRISM_DETECT_NSFW",
        "photoprism_upload_nsfw" to "PHOTOPRISM_UPLOAD_NSFW",
    ).joinToString("") { (key, name) -> whenOn(settings, key, name, "true") }

    fun immich(settings: ServiceSettings): String = changed(settings, "immich_log_level", "IMMICH_LOG_LEVEL")

    /** The setting wins over the host name */
    fun jellyfinUrl(settings: ServiceSettings, hostname: String): String =
        settings.valueForKey("jellyfin_published_url").ifEmpty { "https://$hostname" }

    fun anythingLlm(settings: ServiceSettings): String =
        whenOn(settings, "anythingllm_disable_telemetry", "DISABLE_TELEMETRY", "true")
}
