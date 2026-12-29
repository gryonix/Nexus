package com.skaymer.gryonixnexus.catalog

/** App settings that only add compose environment lines */
internal object AppSettingRegistryExtra {
    val all: List<AppSetting> get() = ollama + n8n + passbolt + photoprism + others

    private fun choices(vararg pairs: Pair<String, String>): AppSetting.Kind =
        AppSetting.Kind.Choices(pairs.map { AppSetting.Choice(it.first, it.second) })

    private val ollama = listOf(
        AppSetting(
            key = "ollama_keep_alive", service = ServiceID.OLLAMA, group = AppSetting.Group.PARAMETERS,
            kind = choices("5m" to "5 minutes", "30m" to "30 minutes", "1h" to "1 hour", "24h" to "24 hours",
                "-1" to "Forever"),
            defaultValue = "5m", title = "Keep models loaded",
            note = "How long a model stays in memory after its last request.", needsRestart = true
        ),
        AppSetting(
            key = "ollama_max_loaded_models", service = ServiceID.OLLAMA, group = AppSetting.Group.PARAMETERS,
            kind = choices("0" to "Automatic", "1" to "1", "2" to "2", "3" to "3", "4" to "4"),
            defaultValue = "0", title = "Models loaded at once",
            note = "How many models may sit in memory together. More needs more memory.", needsRestart = true
        ),
        AppSetting(
            key = "ollama_num_parallel", service = ServiceID.OLLAMA, group = AppSetting.Group.PARAMETERS,
            kind = choices("0" to "Automatic", "1" to "1", "2" to "2", "4" to "4"),
            defaultValue = "0", title = "Parallel requests",
            note = "How many requests one model answers at the same time.", needsRestart = true
        ),
        AppSetting(
            key = "ollama_flash_attention", service = ServiceID.OLLAMA, group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.Kind.Toggle, defaultValue = "false", title = "Flash attention",
            note = "Uses less memory on long prompts with supported models and cards.", needsRestart = true
        ),
    )

    private val timezones = listOf(
        "UTC", "Europe/London", "Europe/Berlin", "Europe/Paris", "Europe/Madrid", "Europe/Kiev", "Europe/Moscow",
        "America/New_York", "America/Chicago", "America/Los_Angeles", "Asia/Tokyo", "Asia/Shanghai",
        "Australia/Sydney",
    )

    private val n8n = listOf(
        AppSetting(
            key = "n8n_timezone", service = ServiceID.N8N, group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.choices(timezones), defaultValue = "UTC", title = "Time zone",
            note = "Schedule triggers such as every day at 9 are read in this zone.", needsRestart = true
        ),
        AppSetting(
            key = "n8n_prune_executions", service = ServiceID.N8N, group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.Kind.Toggle, defaultValue = "true", title = "Delete old executions",
            note = "When off, every run is kept and the database keeps growing.", needsRestart = true
        ),
        AppSetting(
            key = "n8n_prune_max_age", service = ServiceID.N8N, group = AppSetting.Group.PARAMETERS,
            kind = choices("168" to "7 days", "336" to "14 days", "720" to "30 days", "2160" to "90 days"),
            defaultValue = "336", title = "Keep executions for",
            note = "Older executions are deleted when deleting is on.", needsRestart = true
        ),
        AppSetting(
            key = "n8n_locale", service = ServiceID.N8N, group = AppSetting.Group.PARAMETERS,
            kind = choices("en" to "English", "de" to "Deutsch"), defaultValue = "en", title = "Editor language",
            note = "The language of the n8n editor.", needsRestart = true
        ),
    )

    private val passbolt = listOf(
        AppSetting(
            key = "passbolt_registration_public", service = ServiceID.PASSBOLT, group = AppSetting.Group.ACCESS,
            kind = AppSetting.Kind.Toggle, defaultValue = "false", title = "Open registration",
            note = "When on, anyone who reaches the server can ask for an account. When off, only an administrator invites people.",
            needsRestart = true,
            confirmation = AppSetting.Confirmation(
                triggerValue = "true",
                title = "Open registration?",
                message = "Anyone who can reach this service can create an account until you close registration again.",
                button = "Open"
            )
        ),
    )

    private fun toggle(
        key: String, title: String, note: String, service: ServiceID,
        group: AppSetting.Group = AppSetting.Group.PARAMETERS,
    ) = AppSetting(
        key = key, service = service, group = group, kind = AppSetting.Kind.Toggle, defaultValue = "false",
        title = title, note = note, needsRestart = true
    )

    private val photoprism = listOf(
        toggle("photoprism_readonly", "Read-only library",
            "Nothing can be uploaded, edited or deleted through PhotoPrism.", ServiceID.PHOTOPRISM),
        toggle("photoprism_disable_webdav", "Turn off WebDAV",
            "Closes the WebDAV endpoint that apps use to sync files.", ServiceID.PHOTOPRISM, AppSetting.Group.ACCESS),
        toggle("photoprism_disable_settings", "Hide settings from users",
            "Only administrators see the settings pages.", ServiceID.PHOTOPRISM, AppSetting.Group.ACCESS),
        toggle("photoprism_detect_nsfw", "Detect adult content",
            "Flags pictures that may be offensive while indexing.", ServiceID.PHOTOPRISM),
        toggle("photoprism_upload_nsfw", "Allow adult content uploads",
            "Accepts uploads that were flagged as offensive.", ServiceID.PHOTOPRISM),
    )

    private val others = listOf(
        AppSetting(
            key = "immich_log_level", service = ServiceID.IMMICH, group = AppSetting.Group.PARAMETERS,
            kind = choices("verbose" to "Verbose", "debug" to "Debug", "log" to "Normal", "warn" to "Warnings",
                "error" to "Errors"),
            defaultValue = "log", title = "Log level",
            note = "How much the server writes to its log.", needsRestart = true
        ),
        AppSetting(
            key = "jellyfin_published_url", service = ServiceID.JELLYFIN, group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.Kind.Text("https://media.example.com", AppSetting.Validation.LINE),
            defaultValue = "", title = "Published address",
            note = "The address Jellyfin gives to clients. Leave empty to use the service address.",
            needsRestart = true
        ),
        toggle("anythingllm_disable_telemetry", "Turn off telemetry",
            "Stops AnythingLLM from sending anonymous usage data.", ServiceID.ANYTHING_LLM),
    )
}
