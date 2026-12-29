/// Every app setting the dashboard offers, by service.
public enum AppSettingRegistry {
    public static func settings(for service: ServiceID) -> [AppSetting] {
        all.filter { $0.service == service }
    }

    public static func setting(key: String) -> AppSetting? {
        all.first { $0.key == key }
    }

    public static let all: [AppSetting] = vaultwarden + forgejo + nextcloud + n8n + pihole + openWebUI + gitlab + crafty + extra + games + runtime + configA + configB + configC

    private static let vaultwarden: [AppSetting] = [
        AppSetting(
            key: "vaultwarden_allow_signups", service: .vaultwarden, group: .access,
            kind: .toggle, defaultValue: "false",
            title: "Open registration",
            note: "When on, anyone who reaches the vault can create an account. Turn it on while you add people, then off again.",
            confirmation: .init(
                triggerValue: "true", title: "Open registration?",
                message: "Anyone who can reach this service can create an account until you close registration again.",
                button: "Open")),
        AppSetting(
            key: "vaultwarden_invitations_allowed", service: .vaultwarden, group: .access,
            kind: .toggle, defaultValue: "true",
            title: "Invitations",
            note: "Organization owners can invite people by email. Invited people can register even while open registration is off.")
    ] + smtp(.vaultwarden, prefix: "vaultwarden")

    private static let openWebUI: [AppSetting] = [
        AppSetting(
            key: "open_webui_allow_signups", service: .openWebUI, group: .access,
            kind: .toggle, defaultValue: "false",
            title: "Open registration",
            note: "When on, anyone who reaches the chat can create an account. Applied to the running service.",
            confirmation: .init(
                triggerValue: "true", title: "Open registration?",
                message: "Anyone who can reach this service can create an account until you close registration again.",
                button: "Open")),
        AppSetting(
            key: "open_webui_default_role", service: .openWebUI, group: .access,
            kind: .choice([
                AppSetting.Choice(value: "pending", title: "Pending approval"),
                AppSetting.Choice(value: "user", title: "User")
            ]), defaultValue: "pending",
            title: "Role of new accounts",
            note: "Pending accounts cannot use the chat until an administrator approves them. Applied to the running service.")
    ]

    private static let gitlab: [AppSetting] = [
        AppSetting(
            key: "gitlab_open_registration", service: .gitlab, group: .access,
            kind: .toggle, defaultValue: "false",
            title: "Open registration",
            note: "When on, anyone who reaches GitLab can create an account. Applied to the running service.",
            confirmation: .init(
                triggerValue: "true", title: "Open registration?",
                message: "Anyone who can reach this service can create an account until you close registration again.",
                button: "Open"))
    ]

    private static let crafty: [AppSetting] = [
        AppSetting(
            key: "crafty_timezone", service: .craftyController, group: .parameters,
            kind: .choice(AppSetting.Choice.list(["Etc/UTC", "Europe/London", "Europe/Berlin", "Europe/Kyiv", "Europe/Moscow", "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles", "Asia/Dubai", "Asia/Kolkata", "Asia/Tokyo", "Australia/Sydney"])), defaultValue: "Etc/UTC",
            title: "Time zone",
            note: "The time zone Crafty uses for schedules and logs.",
            needsRestart: true)
    ]

    private static let n8n: [AppSetting] = smtp(.n8n, prefix: "n8n")

    private static let forgejo: [AppSetting] = [
        AppSetting(
            key: "forgejo_open_registration", service: .forgejo, group: .access,
            kind: .toggle, defaultValue: "false",
            title: "Open registration",
            note: "When on, anyone who reaches the forge can create an account. When off, only an administrator creates accounts.",
            confirmation: .init(
                triggerValue: "true", title: "Open registration?",
                message: "Anyone who can reach this service can create an account until you close registration again.",
                button: "Open")),
        AppSetting(
            key: "forgejo_require_signin", service: .forgejo, group: .access,
            kind: .toggle, defaultValue: "false",
            title: "Sign-in required to browse",
            note: "When on, visitors must sign in to see any page, including public repositories.")
    ] + smtp(.forgejo, prefix: "forgejo")

    private static let nextcloud: [AppSetting] = [
        AppSetting(
            key: "nextcloud_upload_limit", service: .nextcloud, group: .parameters,
            kind: .choice(AppSetting.Choice.list(["512M", "1G", "2G", "4G", "16G"])), defaultValue: "512M",
            title: "Upload limit",
            note: "The largest file a browser can upload in one piece.",
            needsRestart: true),
        AppSetting(
            key: "nextcloud_memory_limit", service: .nextcloud, group: .parameters,
            kind: .choice(AppSetting.Choice.list(["512M", "1G", "2G", "4G"])), defaultValue: "512M",
            title: "PHP memory limit",
            note: "How much memory one request may use. Raise it if large files or previews fail.",
            needsRestart: true)
    ]

    private static func smtp(_ service: ServiceID, prefix: String) -> [AppSetting] {
        func make(_ name: String, _ kind: AppSetting.Kind, _ defaultValue: String,
                  _ title: String, _ note: String) -> AppSetting {
            AppSetting(key: "\(prefix)_smtp_\(name)", service: service, group: .mail, kind: kind,
                       defaultValue: defaultValue, title: title, note: note, needsRestart: true)
        }
        return [
            make("host", .text(placeholder: "smtp.example.com", validation: .host), "", "Mail server",
                 "The outgoing mail server. Leave empty to send no mail."),
            make("port", .choice(AppSetting.Choice.list(["25", "465", "587"])), "587", "Port",
                 "587 for STARTTLS, 465 for SSL, 25 for plain."),
            make("security", .choice([.init(value: "starttls", title: "STARTTLS"),
                                      .init(value: "ssl", title: "SSL"),
                                      .init(value: "none", title: "None")]), "starttls", "Encryption",
                 "How the connection to the mail server is protected."),
            make("username", .text(placeholder: "user@example.com", validation: .line), "", "Username",
                 "Leave empty if the server needs no sign-in."),
            make("password", .secret, "", "Password",
                 "Kept on the server only. The app never shows it again."),
            make("from", .text(placeholder: "noreply@example.com", validation: .email), "", "From address",
                 "The sender address shown on outgoing mail.")
        ]
    }

    private static let pihole: [AppSetting] = [
        AppSetting(
            key: "pihole_dnssec", service: .pihole, group: .parameters,
            kind: .toggle, defaultValue: "false",
            title: "DNSSEC validation",
            note: "Checks that answers from upstream resolvers are signed. Some upstreams and networks break with it on.",
            needsRestart: true),
        AppSetting(
            key: "pihole_privacy_level", service: .pihole, group: .parameters,
            kind: .choice([
                AppSetting.Choice(value: "0", title: "Show everything"),
                AppSetting.Choice(value: "1", title: "Hide domains"),
                AppSetting.Choice(value: "2", title: "Hide domains and clients"),
                AppSetting.Choice(value: "3", title: "Anonymous")
            ]), defaultValue: "0",
            title: "Privacy level",
            note: "How much of each query the log and the statistics keep.",
            needsRestart: true),
        AppSetting(
            key: "pihole_query_logging", service: .pihole, group: .parameters,
            kind: .toggle, defaultValue: "true",
            title: "Query logging",
            note: "When off, Pi-hole keeps no record of individual queries. Blocking still works.",
            needsRestart: true),
        AppSetting(
            key: "pihole_doh", service: .pihole, group: .parameters,
            kind: .toggle, defaultValue: "false",
            title: "DNS over HTTPS",
            note: "Gives your devices a private DNS-over-HTTPS address outside your home. The address holds a secret and is shown after saving. Needs a public domain.",
            needsRestart: true)
    ]
}
