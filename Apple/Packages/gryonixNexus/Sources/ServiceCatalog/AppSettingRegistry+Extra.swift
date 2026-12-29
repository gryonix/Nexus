/// App settings that only add compose environment lines.
extension AppSettingRegistry {
    static let extra: [AppSetting] = ollama + n8nExtra + passbolt + photoprism + others

    private static func choices(_ pairs: [(String, String)]) -> AppSetting.Kind {
        .choice(pairs.map { AppSetting.Choice(value: $0.0, title: $0.1) })
    }

    private static let ollama: [AppSetting] = [
        AppSetting(
            key: "ollama_keep_alive", service: .ollama, group: .parameters,
            kind: choices([("5m", "5 minutes"), ("30m", "30 minutes"), ("1h", "1 hour"),
                           ("24h", "24 hours"), ("-1", "Forever")]),
            defaultValue: "5m", title: "Keep models loaded",
            note: "How long a model stays in memory after its last request.", needsRestart: true),
        AppSetting(
            key: "ollama_max_loaded_models", service: .ollama, group: .parameters,
            kind: choices([("0", "Automatic"), ("1", "1"), ("2", "2"), ("3", "3"), ("4", "4")]),
            defaultValue: "0", title: "Models loaded at once",
            note: "How many models may sit in memory together. More needs more memory.", needsRestart: true),
        AppSetting(
            key: "ollama_num_parallel", service: .ollama, group: .parameters,
            kind: choices([("0", "Automatic"), ("1", "1"), ("2", "2"), ("4", "4")]),
            defaultValue: "0", title: "Parallel requests",
            note: "How many requests one model answers at the same time.", needsRestart: true),
        AppSetting(
            key: "ollama_flash_attention", service: .ollama, group: .parameters,
            kind: .toggle, defaultValue: "false", title: "Flash attention",
            note: "Uses less memory on long prompts with supported models and cards.", needsRestart: true)
    ]

    private static let timezones = ["UTC", "Europe/London", "Europe/Berlin", "Europe/Paris", "Europe/Madrid",
                                    "Europe/Kiev", "Europe/Moscow", "America/New_York", "America/Chicago",
                                    "America/Los_Angeles", "Asia/Tokyo", "Asia/Shanghai", "Australia/Sydney"]

    private static let n8nExtra: [AppSetting] = [
        AppSetting(
            key: "n8n_timezone", service: .n8n, group: .parameters,
            kind: .choice(AppSetting.Choice.list(timezones)), defaultValue: "UTC",
            title: "Time zone", note: "Schedule triggers such as every day at 9 are read in this zone.",
            needsRestart: true),
        AppSetting(
            key: "n8n_prune_executions", service: .n8n, group: .parameters,
            kind: .toggle, defaultValue: "true", title: "Delete old executions",
            note: "When off, every run is kept and the database keeps growing.", needsRestart: true),
        AppSetting(
            key: "n8n_prune_max_age", service: .n8n, group: .parameters,
            kind: choices([("168", "7 days"), ("336", "14 days"), ("720", "30 days"), ("2160", "90 days")]),
            defaultValue: "336", title: "Keep executions for",
            note: "Older executions are deleted when deleting is on.", needsRestart: true),
        AppSetting(
            key: "n8n_locale", service: .n8n, group: .parameters,
            kind: choices([("en", "English"), ("de", "Deutsch")]), defaultValue: "en",
            title: "Editor language", note: "The language of the n8n editor.", needsRestart: true)
    ]

    private static let passbolt: [AppSetting] = [
        AppSetting(
            key: "passbolt_registration_public", service: .passbolt, group: .access,
            kind: .toggle, defaultValue: "false", title: "Open registration",
            note: "When on, anyone who reaches the server can ask for an account. When off, only an administrator invites people.",
            needsRestart: true,
            confirmation: .init(
                triggerValue: "true", title: "Open registration?",
                message: "Anyone who can reach this service can create an account until you close registration again.",
                button: "Open"))
    ]

    private static func toggle(_ key: String, _ title: String, _ note: String,
                               service: ServiceID, group: AppSetting.Group = .parameters) -> AppSetting {
        AppSetting(key: key, service: service, group: group, kind: .toggle, defaultValue: "false",
                   title: title, note: note, needsRestart: true)
    }

    private static let photoprism: [AppSetting] = [
        toggle("photoprism_readonly", "Read-only library",
               "Nothing can be uploaded, edited or deleted through PhotoPrism.", service: .photoprism),
        toggle("photoprism_disable_webdav", "Turn off WebDAV",
               "Closes the WebDAV endpoint that apps use to sync files.", service: .photoprism, group: .access),
        toggle("photoprism_disable_settings", "Hide settings from users",
               "Only administrators see the settings pages.", service: .photoprism, group: .access),
        toggle("photoprism_detect_nsfw", "Detect adult content",
               "Flags pictures that may be offensive while indexing.", service: .photoprism),
        toggle("photoprism_upload_nsfw", "Allow adult content uploads",
               "Accepts uploads that were flagged as offensive.", service: .photoprism)
    ]

    private static let others: [AppSetting] = [
        AppSetting(
            key: "immich_log_level", service: .immich, group: .parameters,
            kind: choices([("verbose", "Verbose"), ("debug", "Debug"), ("log", "Normal"),
                           ("warn", "Warnings"), ("error", "Errors")]),
            defaultValue: "log", title: "Log level",
            note: "How much the server writes to its log.", needsRestart: true),
        AppSetting(
            key: "jellyfin_published_url", service: .jellyfin, group: .parameters,
            kind: .text(placeholder: "https://media.example.com", validation: .line), defaultValue: "",
            title: "Published address",
            note: "The address Jellyfin gives to clients. Leave empty to use the service address.",
            needsRestart: true),
        toggle("anythingllm_disable_telemetry", "Turn off telemetry",
               "Stops AnythingLLM from sending anonymous usage data.", service: .anythingLLM)
    ]
}
