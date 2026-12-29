import Foundation

/// App settings applied to the running service; no restart.
extension AppSettingRegistry {
    static let runtime: [AppSetting] = nextcloudRuntime + openWebUIRuntime + gitlabRuntime + adguardRuntime + jellyfinRuntime

    private static func live(_ key: String, _ service: ServiceID, _ group: AppSetting.Group, _ kind: AppSetting.Kind,
                             _ defaultValue: String, _ title: String, _ note: String) -> AppSetting {
        AppSetting(key: key, service: service, group: group, kind: kind, defaultValue: defaultValue,
                   title: title, note: note)
    }

    private static func toggle(_ key: String, _ service: ServiceID, _ defaultValue: String,
                               _ title: String, _ note: String) -> AppSetting {
        live(key, service, .parameters, .toggle, defaultValue, title, note)
    }

    private static let unset = AppSetting.Choice(value: "none", title: "Not set")

    private static let nextcloudRuntime: [AppSetting] = nextcloudMail + [
        live("nextcloud_default_phone_region", .nextcloud, .parameters,
             .text(placeholder: "DE", validation: .region), "",
             "Phone number region",
             "Two-letter country code, such as DE, used to read phone numbers without a country prefix."),
        live("nextcloud_maintenance_window_start", .nextcloud, .parameters,
             .choice([unset] + (0...23).map { AppSetting.Choice(value: String($0), title: String(format: "%02d:00 UTC", $0)) }),
             "none", "Maintenance window start", "The hour when background maintenance may start."),
        live("nextcloud_default_language", .nextcloud, .parameters,
             .choice([unset] + languages.map { AppSetting.Choice(value: $0.0, title: $0.1) }),
             "none", "Default language", "The language accounts start with until they choose one."),
        live("nextcloud_default_timezone", .nextcloud, .parameters,
             .choice([unset] + AppSetting.Choice.list(["Etc/UTC", "Europe/London", "Europe/Berlin", "Europe/Kyiv", "Europe/Moscow", "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles", "Asia/Dubai", "Asia/Kolkata", "Asia/Tokyo", "Australia/Sydney"])),
             "none", "Default time zone", "The time zone shown to accounts that have not chosen one.")
    ]

    private static let languages: [(String, String)] = [
        ("en", "English"), ("de", "Deutsch"), ("fr", "Français"), ("es", "Español"), ("it", "Italiano"),
        ("nl", "Nederlands"), ("pl", "Polski"), ("pt_BR", "Português (Brasil)"), ("ru", "Русский"),
        ("uk", "Українська"), ("cs", "Čeština"), ("ja", "日本語"), ("zh_CN", "简体中文")
    ]

    private static let nextcloudMail: [AppSetting] = {
        func mail(_ name: String, _ kind: AppSetting.Kind, _ defaultValue: String,
                  _ title: String, _ note: String) -> AppSetting {
            live("nextcloud_smtp_\(name)", .nextcloud, .mail, kind, defaultValue, title, note)
        }
        return [
            mail("host", .text(placeholder: "smtp.example.com", validation: .host), "", "Mail server",
                 "The outgoing mail server. Leave empty to send no mail."),
            mail("port", .choice(AppSetting.Choice.list(["25", "465", "587"])), "587", "Port",
                 "587 for STARTTLS, 465 for SSL, 25 for plain."),
            mail("security", .choice([.init(value: "starttls", title: "STARTTLS"),
                                      .init(value: "ssl", title: "SSL"),
                                      .init(value: "none", title: "None")]), "starttls", "Encryption",
                 "How the connection to the mail server is protected."),
            mail("username", .text(placeholder: "user@example.com", validation: .line), "", "Username",
                 "Leave empty if the server needs no sign-in."),
            mail("password", .secret, "", "Password",
                 "Kept on the server only. The app never shows it again."),
            mail("from", .text(placeholder: "noreply@example.com", validation: .email), "", "From address",
                 "The sender address shown on outgoing mail.")
        ]
    }()

    private static let openWebUIRuntime: [AppSetting] = [
        toggle("open_webui_community_sharing", .openWebUI, "true", "Community sharing",
               "Lets people share chats and models to the Open WebUI community site."),
        toggle("open_webui_message_rating", .openWebUI, "true", "Message rating",
               "Shows thumbs up and thumbs down under replies."),
        toggle("open_webui_api_keys", .openWebUI, "false", "API keys",
               "Lets accounts create API keys for scripts and tools."),
        toggle("open_webui_folders", .openWebUI, "true", "Chat folders",
               "Lets people group chats into folders."),
        toggle("open_webui_memories", .openWebUI, "true", "Memories",
               "Lets the chat remember facts about a person between conversations."),
        toggle("open_webui_channels", .openWebUI, "false", "Channels",
               "Adds shared channels for conversations between people.")
    ]

    private static let gitlabRuntime: [AppSetting] = [
        live("gitlab_default_projects_limit", .gitlab, .parameters,
             .choice([.init(value: "0", title: "None"), .init(value: "10", title: "10"),
                      .init(value: "100", title: "100"), .init(value: "100000", title: "100000")]),
             "100000", "Projects per new account", "How many projects a new account may create."),
        toggle("gitlab_require_admin_approval", .gitlab, "false", "Approve new accounts",
               "New accounts stay blocked until an administrator approves them."),
        live("gitlab_email_confirmation", .gitlab, .access,
             .choice([.init(value: "off", title: "Off"), .init(value: "soft", title: "Soft"),
                      .init(value: "hard", title: "Hard")]),
             "off", "Email confirmation",
             "Whether new accounts must confirm their email address. Soft allows sign-in for a few days first."),
        toggle("gitlab_gravatar", .gitlab, "true", "Gravatar avatars",
               "Shows avatars from the Gravatar service by email address.")
    ]

    private static let adguardRuntime: [AppSetting] = [
        toggle("adguard_safe_browsing", .adguardHome, "false", "Safe browsing",
               "Blocks sites known for malware and phishing."),
        toggle("adguard_parental_control", .adguardHome, "false", "Parental control",
               "Blocks adult content."),
        toggle("adguard_safe_search", .adguardHome, "false", "Safe search",
               "Forces safe search on the major search engines."),
        toggle("adguard_query_log", .adguardHome, "true", "Query log",
               "When off, AdGuard Home keeps no log of queries."),
        toggle("adguard_home_dns", .adguardHome, "false", "DNS for the home network",
               "Answers DNS at this server's home address, for devices at home and over VPN only. Enter that address as the local DNS server in your router. Works on a server at home only."),
        toggle("adguard_doh", .adguardHome, "false", "DNS over HTTPS",
               "Gives your devices a private DNS-over-HTTPS address outside your home. The address holds a secret and is shown after saving. Needs a public domain.")
    ]

    private static let jellyfinRuntime: [AppSetting] = [
        toggle("jellyfin_quick_connect", .jellyfin, "true", "Quick Connect",
               "Lets people sign in on a new device with a short code.")
    ]
}
