/// Compose environment lines for app settings that differ from their default.
enum AppSettingEnvLines {
    private static func line(_ name: String, _ value: String) -> String {
        "\n      \(name): \"\(value)\""
    }

    private static func changed(_ settings: ServiceSettings, _ key: String, _ name: String) -> String {
        settings.isChanged(key: key) ? line(name, settings.value(forKey: key)) : ""
    }

    private static func whenOn(_ settings: ServiceSettings, _ key: String, _ name: String, _ shown: String) -> String {
        settings.isOn(key: key) ? line(name, shown) : ""
    }

    static func ollama(_ settings: ServiceSettings) -> String {
        changed(settings, "ollama_keep_alive", "OLLAMA_KEEP_ALIVE")
            + changed(settings, "ollama_max_loaded_models", "OLLAMA_MAX_LOADED_MODELS")
            + changed(settings, "ollama_num_parallel", "OLLAMA_NUM_PARALLEL")
            + whenOn(settings, "ollama_flash_attention", "OLLAMA_FLASH_ATTENTION", "1")
    }

    static func n8nTimezone(_ settings: ServiceSettings) -> String {
        settings.value(forKey: "n8n_timezone")
    }

    static func n8n(_ settings: ServiceSettings) -> String {
        let prune = settings.isOn(key: "n8n_prune_executions") ? "" : line("EXECUTIONS_DATA_PRUNE", "false")
        return prune + changed(settings, "n8n_prune_max_age", "EXECUTIONS_DATA_MAX_AGE")
            + changed(settings, "n8n_locale", "N8N_DEFAULT_LOCALE")
    }

    static func passbolt(_ settings: ServiceSettings) -> String {
        whenOn(settings, "passbolt_registration_public", "PASSBOLT_REGISTRATION_PUBLIC", "true")
    }

    static func photoprism(_ settings: ServiceSettings) -> String {
        [("photoprism_readonly", "PHOTOPRISM_READONLY"),
         ("photoprism_disable_webdav", "PHOTOPRISM_DISABLE_WEBDAV"),
         ("photoprism_disable_settings", "PHOTOPRISM_DISABLE_SETTINGS"),
         ("photoprism_detect_nsfw", "PHOTOPRISM_DETECT_NSFW"),
         ("photoprism_upload_nsfw", "PHOTOPRISM_UPLOAD_NSFW")]
            .map { whenOn(settings, $0.0, $0.1, "true") }.joined()
    }

    static func immich(_ settings: ServiceSettings) -> String {
        changed(settings, "immich_log_level", "IMMICH_LOG_LEVEL")
    }

    /// The setting wins over the host name
    static func jellyfinURL(_ settings: ServiceSettings, hostname: String) -> String {
        let custom = settings.value(forKey: "jellyfin_published_url")
        return custom.isEmpty ? "https://\(hostname)" : custom
    }

    static func anythingLLM(_ settings: ServiceSettings) -> String {
        whenOn(settings, "anythingllm_disable_telemetry", "DISABLE_TELEMETRY", "true")
    }
}
