package com.skaymer.gryonixnexus.catalog

/** App settings applied to the running service; no restart. */
internal object AppSettingRegistryRuntime {
    private val unset = AppSetting.Choice("none", "Not set")

    private fun live(
        key: String, service: ServiceID, group: AppSetting.Group, kind: AppSetting.Kind,
        default: String, title: String, note: String,
    ) = AppSetting(
        key = key, service = service, group = group, kind = kind, defaultValue = default,
        title = title, note = note,
    )

    private fun toggle(key: String, service: ServiceID, default: String, title: String, note: String) =
        live(key, service, AppSetting.Group.PARAMETERS, AppSetting.Kind.Toggle, default, title, note)

    private val languages = listOf(
        "en" to "English", "de" to "Deutsch", "fr" to "Français", "es" to "Español", "it" to "Italiano",
        "nl" to "Nederlands", "pl" to "Polski", "pt_BR" to "Português (Brasil)", "ru" to "Русский",
        "uk" to "Українська", "cs" to "Čeština", "ja" to "日本語", "zh_CN" to "简体中文",
    )

    private val zones = listOf(
        "Etc/UTC", "Europe/London", "Europe/Berlin", "Europe/Kyiv", "Europe/Moscow", "America/New_York",
        "America/Chicago", "America/Denver", "America/Los_Angeles", "Asia/Dubai", "Asia/Kolkata", "Asia/Tokyo",
        "Australia/Sydney",
    )

    private fun nextcloudMail(): List<AppSetting> {
        fun mail(name: String, kind: AppSetting.Kind, default: String, title: String, note: String) = live(
            "nextcloud_smtp_$name", ServiceID.NEXTCLOUD, AppSetting.Group.MAIL, kind, default, title, note,
        )
        return listOf(
            mail("host", AppSetting.Kind.Text("smtp.example.com", AppSetting.Validation.HOST), "", "Mail server",
                "The outgoing mail server. Leave empty to send no mail."),
            mail("port", AppSetting.choices(listOf("25", "465", "587")), "587", "Port",
                "587 for STARTTLS, 465 for SSL, 25 for plain."),
            mail("security", AppSetting.Kind.Choices(listOf(
                AppSetting.Choice("starttls", "STARTTLS"), AppSetting.Choice("ssl", "SSL"),
                AppSetting.Choice("none", "None"),
            )), "starttls", "Encryption", "How the connection to the mail server is protected."),
            mail("username", AppSetting.Kind.Text("user@example.com", AppSetting.Validation.LINE), "", "Username",
                "Leave empty if the server needs no sign-in."),
            mail("password", AppSetting.Kind.Secret, "", "Password",
                "Kept on the server only. The app never shows it again."),
            mail("from", AppSetting.Kind.Text("noreply@example.com", AppSetting.Validation.EMAIL), "", "From address",
                "The sender address shown on outgoing mail."),
        )
    }

    private val nextcloud = nextcloudMail() + listOf(
        live("nextcloud_default_phone_region", ServiceID.NEXTCLOUD, AppSetting.Group.PARAMETERS,
            AppSetting.Kind.Text("DE", AppSetting.Validation.REGION), "", "Phone number region",
            "Two-letter country code, such as DE, used to read phone numbers without a country prefix."),
        live("nextcloud_maintenance_window_start", ServiceID.NEXTCLOUD, AppSetting.Group.PARAMETERS,
            AppSetting.Kind.Choices(listOf(unset) + (0..23).map { AppSetting.Choice("$it", "%02d:00 UTC".format(it)) }),
            "none", "Maintenance window start", "The hour when background maintenance may start."),
        live("nextcloud_default_language", ServiceID.NEXTCLOUD, AppSetting.Group.PARAMETERS,
            AppSetting.Kind.Choices(listOf(unset) + languages.map { AppSetting.Choice(it.first, it.second) }),
            "none", "Default language", "The language accounts start with until they choose one."),
        live("nextcloud_default_timezone", ServiceID.NEXTCLOUD, AppSetting.Group.PARAMETERS,
            AppSetting.Kind.Choices(listOf(unset) + zones.map { AppSetting.Choice(it, it) }),
            "none", "Default time zone", "The time zone shown to accounts that have not chosen one."),
    )

    private val openWebUI = listOf(
        toggle("open_webui_community_sharing", ServiceID.OPEN_WEB_UI, "true", "Community sharing",
            "Lets people share chats and models to the Open WebUI community site."),
        toggle("open_webui_message_rating", ServiceID.OPEN_WEB_UI, "true", "Message rating",
            "Shows thumbs up and thumbs down under replies."),
        toggle("open_webui_api_keys", ServiceID.OPEN_WEB_UI, "false", "API keys",
            "Lets accounts create API keys for scripts and tools."),
        toggle("open_webui_folders", ServiceID.OPEN_WEB_UI, "true", "Chat folders",
            "Lets people group chats into folders."),
        toggle("open_webui_memories", ServiceID.OPEN_WEB_UI, "true", "Memories",
            "Lets the chat remember facts about a person between conversations."),
        toggle("open_webui_channels", ServiceID.OPEN_WEB_UI, "false", "Channels",
            "Adds shared channels for conversations between people."),
    )

    private val gitlab = listOf(
        live("gitlab_default_projects_limit", ServiceID.GITLAB, AppSetting.Group.PARAMETERS,
            AppSetting.Kind.Choices(listOf(
                AppSetting.Choice("0", "None"), AppSetting.Choice("10", "10"),
                AppSetting.Choice("100", "100"), AppSetting.Choice("100000", "100000"),
            )), "100000", "Projects per new account", "How many projects a new account may create."),
        toggle("gitlab_require_admin_approval", ServiceID.GITLAB, "false", "Approve new accounts",
            "New accounts stay blocked until an administrator approves them."),
        live("gitlab_email_confirmation", ServiceID.GITLAB, AppSetting.Group.ACCESS,
            AppSetting.Kind.Choices(listOf(
                AppSetting.Choice("off", "Off"), AppSetting.Choice("soft", "Soft"), AppSetting.Choice("hard", "Hard"),
            )), "off", "Email confirmation",
            "Whether new accounts must confirm their email address. Soft allows sign-in for a few days first."),
        toggle("gitlab_gravatar", ServiceID.GITLAB, "true", "Gravatar avatars",
            "Shows avatars from the Gravatar service by email address."),
    )

    private val adguard = listOf(
        toggle("adguard_safe_browsing", ServiceID.ADGUARD_HOME, "false", "Safe browsing",
            "Blocks sites known for malware and phishing."),
        toggle("adguard_parental_control", ServiceID.ADGUARD_HOME, "false", "Parental control",
            "Blocks adult content."),
        toggle("adguard_safe_search", ServiceID.ADGUARD_HOME, "false", "Safe search",
            "Forces safe search on the major search engines."),
        toggle("adguard_query_log", ServiceID.ADGUARD_HOME, "true", "Query log",
            "When off, AdGuard Home keeps no log of queries."),
        toggle("adguard_home_dns", ServiceID.ADGUARD_HOME, "false", "DNS for the home network",
            "Answers DNS at this server's home address, for devices at home and over VPN only. Enter that address as the local DNS server in your router. Works on a server at home only."),
        toggle("adguard_doh", ServiceID.ADGUARD_HOME, "false", "DNS over HTTPS",
            "Gives your devices a private DNS-over-HTTPS address outside your home. The address holds a secret and is shown after saving. Needs a public domain."),
    )

    private val jellyfin = listOf(
        toggle("jellyfin_quick_connect", ServiceID.JELLYFIN, "true", "Quick Connect",
            "Lets people sign in on a new device with a short code."),
    )

    val all: List<AppSetting> = nextcloud + openWebUI + gitlab + adguard + jellyfin
}
