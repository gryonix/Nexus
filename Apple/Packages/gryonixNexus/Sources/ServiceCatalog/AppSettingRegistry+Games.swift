/// Game-server and extra access settings that only change compose env lines.
extension AppSettingRegistry {
    static let games: [AppSetting] = minecraftJava + minecraftBedrock + extraAccess

    private static func choice(_ key: String, _ service: ServiceID, _ values: [AppSetting.Choice], _ def: String,
                               _ title: String, _ note: String,
                               group: AppSetting.Group = .parameters) -> AppSetting {
        AppSetting(key: key, service: service, group: group, kind: .choice(values), defaultValue: def,
                   title: title, note: note, needsRestart: true)
    }

    private static func toggle(_ key: String, _ service: ServiceID, _ def: String,
                               _ title: String, _ note: String,
                               group: AppSetting.Group = .parameters) -> AppSetting {
        AppSetting(key: key, service: service, group: group, kind: .toggle, defaultValue: def,
                   title: title, note: note, needsRestart: true)
    }

    private static func text(_ key: String, _ service: ServiceID, _ placeholder: String,
                             _ validation: AppSetting.Validation, _ title: String, _ note: String,
                             group: AppSetting.Group = .parameters) -> AppSetting {
        AppSetting(key: key, service: service, group: group,
                   kind: .text(placeholder: placeholder, validation: validation), defaultValue: "",
                   title: title, note: note, needsRestart: true)
    }

    private static let difficulties: [AppSetting.Choice] = [
        .init(value: "peaceful", title: "Peaceful"), .init(value: "easy", title: "Easy"),
        .init(value: "normal", title: "Normal"), .init(value: "hard", title: "Hard")
    ]
    private static let players = AppSetting.Choice.list(["5", "10", "20", "50", "100"])
    private static let gameModes: [AppSetting.Choice] = [
        .init(value: "survival", title: "Survival"), .init(value: "creative", title: "Creative"),
        .init(value: "adventure", title: "Adventure")
    ]

    private static let minecraftJava: [AppSetting] = [
        choice("minecraft_java_difficulty", .minecraftJava, difficulties, "easy", "Difficulty",
               "How hard monsters and hunger are for everyone on the server."),
        choice("minecraft_java_gamemode", .minecraftJava,
               gameModes + [.init(value: "spectator", title: "Spectator")], "survival", "Game mode",
               "The mode new players start in."),
        choice("minecraft_java_max_players", .minecraftJava, players, "20", "Maximum players",
               "How many people can be on the server at once."),
        toggle("minecraft_java_online_mode", .minecraftJava, "true", "Verify accounts",
               "When on, only players with a paid Minecraft account can join. Turn it off only for a trusted network."),
        toggle("minecraft_java_enable_whitelist", .minecraftJava, "false", "Whitelist",
               "When on, only players on the whitelist can join."),
        toggle("minecraft_java_pvp", .minecraftJava, "true", "Player fighting",
               "When off, players cannot hurt each other."),
        text("minecraft_java_motd", .minecraftJava, "A Minecraft Server", .name, "Server message",
             "The line shown under the server name in the server list. Up to 59 letters, digits and simple punctuation."),
        choice("minecraft_java_view_distance", .minecraftJava,
               AppSetting.Choice.list(["6", "10", "12", "16", "24"]), "10", "View distance",
               "How many chunks around a player the server sends. Higher uses more memory and processor.")
    ]

    private static let minecraftBedrock: [AppSetting] = [
        choice("minecraft_bedrock_difficulty", .minecraftBedrock, difficulties, "easy", "Difficulty",
               "How hard monsters and hunger are for everyone on the server."),
        choice("minecraft_bedrock_gamemode", .minecraftBedrock, gameModes, "survival", "Game mode",
               "The mode new players start in."),
        choice("minecraft_bedrock_max_players", .minecraftBedrock, players, "10", "Maximum players",
               "How many people can be on the server at once."),
        toggle("minecraft_bedrock_allow_cheats", .minecraftBedrock, "false", "Allow cheats",
               "When on, operators can use commands such as changing the time or game mode."),
        toggle("minecraft_bedrock_online_mode", .minecraftBedrock, "true", "Verify accounts",
               "When on, players must sign in to Xbox Live. Turn it off only for a trusted network."),
        text("minecraft_bedrock_server_name", .minecraftBedrock, "Dedicated Server", .name, "Server name",
             "The name shown in the server list. Up to 59 letters, digits and simple punctuation.")
    ]

    private static let extraAccess: [AppSetting] = [
        text("vaultwarden_signups_domains", .vaultwarden, "example.com,example.org", .hostList,
             "Allowed sign-up domains",
             "Only email addresses from these domains can register. Separate domains with commas. Leave empty to allow any.",
             group: .access),
        toggle("vaultwarden_show_password_hint", .vaultwarden, "false", "Show password hints",
               "When on, the login page shows a master password hint to anyone who asks. Hints weaken a vault.",
               group: .access),
        choice("vaultwarden_org_creation", .vaultwarden,
               [.init(value: "all", title: "Everyone"), .init(value: "none", title: "Nobody")], "all",
               "Who can create organizations", "Nobody blocks new organizations. Existing ones keep working.",
               group: .access),
        toggle("forgejo_disable_gravatar", .forgejo, "false", "Disable Gravatar",
               "When on, avatars are never fetched from Gravatar."),
        toggle("forgejo_keep_email_private", .forgejo, "false", "Hide emails by default",
               "When on, new accounts keep their email address private."),
        toggle("forgejo_push_to_create", .forgejo, "false", "Create repositories by pushing",
               "When on, pushing to a repository that does not exist yet creates it."),
        choice("nextcloud_body_limit", .nextcloud, [
            .init(value: "1073741824", title: "1 GB"), .init(value: "2147483648", title: "2 GB"),
            .init(value: "4294967296", title: "4 GB"), .init(value: "17179869184", title: "16 GB"),
            .init(value: "0", title: "No limit")
        ], "1073741824", "Request size limit",
               "The largest single request the web server accepts. Raise it together with the upload limit.")
    ]
}

/// Maps changed app settings to compose env lines
enum AppSettingEnv {
    static let java = [
        ("DIFFICULTY", "minecraft_java_difficulty"), ("MODE", "minecraft_java_gamemode"),
        ("MAX_PLAYERS", "minecraft_java_max_players"), ("ONLINE_MODE", "minecraft_java_online_mode"),
        ("ENABLE_WHITELIST", "minecraft_java_enable_whitelist"), ("PVP", "minecraft_java_pvp"),
        ("MOTD", "minecraft_java_motd"), ("VIEW_DISTANCE", "minecraft_java_view_distance")
    ]
    static let bedrock = [
        ("DIFFICULTY", "minecraft_bedrock_difficulty"), ("GAMEMODE", "minecraft_bedrock_gamemode"),
        ("MAX_PLAYERS", "minecraft_bedrock_max_players"), ("ALLOW_CHEATS", "minecraft_bedrock_allow_cheats"),
        ("ONLINE_MODE", "minecraft_bedrock_online_mode"), ("SERVER_NAME", "minecraft_bedrock_server_name")
    ]
    static let vaultwarden = [
        ("SIGNUPS_DOMAINS_WHITELIST", "vaultwarden_signups_domains"),
        ("SHOW_PASSWORD_HINT", "vaultwarden_show_password_hint"),
        ("ORG_CREATION_USERS", "vaultwarden_org_creation")
    ]
    static let qdrant = [
        ("QDRANT__LOG_LEVEL", "qdrant_log_level"),
        ("QDRANT__TELEMETRY_DISABLED", "qdrant_telemetry_disabled"),
        ("QDRANT__SERVICE__MAX_REQUEST_SIZE_MB", "qdrant_max_request_mb"),
        ("QDRANT__SERVICE__ENABLE_CORS", "qdrant_enable_cors"),
        ("QDRANT__STORAGE__PERFORMANCE__MAX_SEARCH_THREADS", "qdrant_max_search_threads")
    ]
    static let forgejo = [
        ("FORGEJO__picture__DISABLE_GRAVATAR", "forgejo_disable_gravatar"),
        ("FORGEJO__service__DEFAULT_KEEP_EMAIL_PRIVATE", "forgejo_keep_email_private"),
        ("FORGEJO__repository__ENABLE_PUSH_CREATE_USER", "forgejo_push_to_create")
    ]

    /// One indented line per changed setting
    static func lines(_ context: ServiceContext, _ table: [(String, String)]) -> [String] {
        table.filter { context.settings.isChanged(key: $0.1) }
            .map { "      \($0.0): \"\(context.settings.value(forKey: $0.1))\"" }
    }

    /// The same lines, each led by a newline
    static func leading(_ context: ServiceContext, _ table: [(String, String)]) -> String {
        lines(context, table).map { "\n" + $0 }.joined()
    }
}
