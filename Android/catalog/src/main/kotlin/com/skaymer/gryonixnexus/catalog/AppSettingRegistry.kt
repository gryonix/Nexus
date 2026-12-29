package com.skaymer.gryonixnexus.catalog

/** Every app setting the app offers, by service. */
object AppSettingRegistry {
    fun settings(service: ServiceID): List<AppSetting> = all.filter { it.service == service }

    fun setting(key: String): AppSetting? = all.firstOrNull { it.key == key }

    private val openRegistration = AppSetting.Confirmation(
        triggerValue = "true",
        title = "Open registration?",
        message = "Anyone who can reach this service can create an account until you close registration again.",
        button = "Open"
    )

    private val vaultwarden = listOf(
        AppSetting(
            key = "vaultwarden_allow_signups", service = ServiceID.VAULTWARDEN,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "Open registration",
            note = "When on, anyone who reaches the vault can create an account. Turn it on while you add people, then off again.",
            confirmation = openRegistration
        ),
        AppSetting(
            key = "vaultwarden_invitations_allowed", service = ServiceID.VAULTWARDEN,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "true",
            title = "Invitations",
            note = "Organization owners can invite people by email. Invited people can register even while open registration is off."
        )
    ) + smtp(ServiceID.VAULTWARDEN, "vaultwarden")

    private val openWebUI = listOf(
        AppSetting(
            key = "open_webui_allow_signups", service = ServiceID.OPEN_WEB_UI,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "Open registration",
            note = "When on, anyone who reaches the chat can create an account. Applied to the running service.",
            confirmation = openRegistration
        ),
        AppSetting(
            key = "open_webui_default_role", service = ServiceID.OPEN_WEB_UI,
            group = AppSetting.Group.ACCESS,
            kind = AppSetting.Kind.Choices(
                listOf(AppSetting.Choice("pending", "Pending approval"), AppSetting.Choice("user", "User"))
            ),
            defaultValue = "pending",
            title = "Role of new accounts",
            note = "Pending accounts cannot use the chat until an administrator approves them. Applied to the running service."
        )
    )

    private val gitlab = listOf(
        AppSetting(
            key = "gitlab_open_registration", service = ServiceID.GITLAB,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "Open registration",
            note = "When on, anyone who reaches GitLab can create an account. Applied to the running service.",
            confirmation = openRegistration
        )
    )

    private val crafty = listOf(
        AppSetting(
            key = "crafty_timezone", service = ServiceID.CRAFTY_CONTROLLER,
            group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.choices(listOf("Etc/UTC", "Europe/London", "Europe/Berlin", "Europe/Kyiv", "Europe/Moscow", "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles", "Asia/Dubai", "Asia/Kolkata", "Asia/Tokyo", "Australia/Sydney")), defaultValue = "Etc/UTC",
            title = "Time zone",
            note = "The time zone Crafty uses for schedules and logs.",
            needsRestart = true
        )
    )

    private val n8n = smtp(ServiceID.N8N, "n8n")

    private val forgejo = listOf(
        AppSetting(
            key = "forgejo_open_registration", service = ServiceID.FORGEJO,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "Open registration",
            note = "When on, anyone who reaches the forge can create an account. When off, only an administrator creates accounts.",
            confirmation = openRegistration
        ),
        AppSetting(
            key = "forgejo_require_signin", service = ServiceID.FORGEJO,
            group = AppSetting.Group.ACCESS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "Sign-in required to browse",
            note = "When on, visitors must sign in to see any page, including public repositories."
        )
    ) + smtp(ServiceID.FORGEJO, "forgejo")

    private val nextcloud = listOf(
        AppSetting(
            key = "nextcloud_upload_limit", service = ServiceID.NEXTCLOUD,
            group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.choices(listOf("512M", "1G", "2G", "4G", "16G")), defaultValue = "512M",
            title = "Upload limit",
            note = "The largest file a browser can upload in one piece.",
            needsRestart = true
        ),
        AppSetting(
            key = "nextcloud_memory_limit", service = ServiceID.NEXTCLOUD,
            group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.choices(listOf("512M", "1G", "2G", "4G")), defaultValue = "512M",
            title = "PHP memory limit",
            note = "How much memory one request may use. Raise it if large files or previews fail.",
            needsRestart = true
        )
    )

    private fun smtp(service: ServiceID, prefix: String): List<AppSetting> {
        fun make(name: String, kind: AppSetting.Kind, default: String, title: String, note: String) = AppSetting(
            key = "${prefix}_smtp_$name", service = service, group = AppSetting.Group.MAIL, kind = kind,
            defaultValue = default, title = title, note = note, needsRestart = true,
        )
        return listOf(
            make("host", AppSetting.Kind.Text("smtp.example.com", AppSetting.Validation.HOST), "", "Mail server",
                "The outgoing mail server. Leave empty to send no mail."),
            make("port", AppSetting.choices(listOf("25", "465", "587")), "587", "Port",
                "587 for STARTTLS, 465 for SSL, 25 for plain."),
            make("security", AppSetting.Kind.Choices(listOf(
                AppSetting.Choice("starttls", "STARTTLS"), AppSetting.Choice("ssl", "SSL"),
                AppSetting.Choice("none", "None"),
            )), "starttls", "Encryption", "How the connection to the mail server is protected."),
            make("username", AppSetting.Kind.Text("user@example.com", AppSetting.Validation.LINE), "", "Username",
                "Leave empty if the server needs no sign-in."),
            make("password", AppSetting.Kind.Secret, "", "Password",
                "Kept on the server only. The app never shows it again."),
            make("from", AppSetting.Kind.Text("noreply@example.com", AppSetting.Validation.EMAIL), "", "From address",
                "The sender address shown on outgoing mail."),
        )
    }

    private val pihole = listOf(
        AppSetting(
            key = "pihole_dnssec", service = ServiceID.PIHOLE,
            group = AppSetting.Group.PARAMETERS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "DNSSEC validation",
            note = "Checks that answers from upstream resolvers are signed. Some upstreams and networks break with it on.",
            needsRestart = true
        ),
        AppSetting(
            key = "pihole_privacy_level", service = ServiceID.PIHOLE,
            group = AppSetting.Group.PARAMETERS,
            kind = AppSetting.Kind.Choices(
                listOf(
                    AppSetting.Choice("0", "Show everything"),
                    AppSetting.Choice("1", "Hide domains"),
                    AppSetting.Choice("2", "Hide domains and clients"),
                    AppSetting.Choice("3", "Anonymous")
                )
            ),
            defaultValue = "0",
            title = "Privacy level",
            note = "How much of each query the log and the statistics keep.",
            needsRestart = true
        ),
        AppSetting(
            key = "pihole_query_logging", service = ServiceID.PIHOLE,
            group = AppSetting.Group.PARAMETERS, kind = AppSetting.Kind.Toggle, defaultValue = "true",
            title = "Query logging",
            note = "When off, Pi-hole keeps no record of individual queries. Blocking still works.",
            needsRestart = true
        ),
        AppSetting(
            key = "pihole_doh", service = ServiceID.PIHOLE,
            group = AppSetting.Group.PARAMETERS, kind = AppSetting.Kind.Toggle, defaultValue = "false",
            title = "DNS over HTTPS",
            note = "Gives your devices a private DNS-over-HTTPS address outside your home. The address holds a secret and is shown after saving. Needs a public domain.",
            needsRestart = true
        )
    )

    val all: List<AppSetting> = vaultwarden + forgejo + nextcloud + n8n + pihole + openWebUI + gitlab + crafty +
        AppSettingRegistryExtra.all + gameAndAccessSettings + AppSettingRegistryRuntime.all +
        AppSettingRegistryConfigA.all +
        configFileSettingsB +
        AppSettingRegistryConfigC.all
}
