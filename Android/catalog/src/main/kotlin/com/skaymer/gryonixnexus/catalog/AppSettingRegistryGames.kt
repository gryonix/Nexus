package com.skaymer.gryonixnexus.catalog

private fun choice(
    key: String, service: ServiceID, values: List<AppSetting.Choice>, default: String, title: String, note: String,
) = AppSetting(
    key, service, AppSetting.Group.PARAMETERS, AppSetting.Kind.Choices(values), default, title, note,
    needsRestart = true,
)

private fun toggle(key: String, service: ServiceID, default: String, title: String, note: String) = AppSetting(
    key, service, AppSetting.Group.PARAMETERS, AppSetting.Kind.Toggle, default, title, note, needsRestart = true,
)

private fun text(
    key: String, service: ServiceID, placeholder: String, validation: AppSetting.Validation, title: String,
    note: String, group: AppSetting.Group = AppSetting.Group.PARAMETERS,
) = AppSetting(
    key, service, group, AppSetting.Kind.Text(placeholder, validation), "", title, note, needsRestart = true,
)

private fun plain(vararg values: String) = values.map { AppSetting.Choice(it, it) }

private fun named(vararg pairs: Pair<String, String>) = pairs.map { AppSetting.Choice(it.first, it.second) }

private val difficulties = named("peaceful" to "Peaceful", "easy" to "Easy", "normal" to "Normal", "hard" to "Hard")
private val gameModes = named("survival" to "Survival", "creative" to "Creative", "adventure" to "Adventure")
private val players = plain("5", "10", "20", "50", "100")
private const val DIFFICULTY_NOTE = "How hard monsters and hunger are for everyone on the server."
private const val MODE_NOTE = "The mode new players start in."
private const val PLAYERS_NOTE = "How many people can be on the server at once."

private val minecraftJava = listOf(
    choice("minecraft_java_difficulty", ServiceID.MINECRAFT_JAVA, difficulties, "easy", "Difficulty", DIFFICULTY_NOTE),
    choice(
        "minecraft_java_gamemode", ServiceID.MINECRAFT_JAVA,
        gameModes + AppSetting.Choice("spectator", "Spectator"), "survival", "Game mode", MODE_NOTE,
    ),
    choice("minecraft_java_max_players", ServiceID.MINECRAFT_JAVA, players, "20", "Maximum players", PLAYERS_NOTE),
    toggle(
        "minecraft_java_online_mode", ServiceID.MINECRAFT_JAVA, "true", "Verify accounts",
        "When on, only players with a paid Minecraft account can join. Turn it off only for a trusted network.",
    ),
    toggle(
        "minecraft_java_enable_whitelist", ServiceID.MINECRAFT_JAVA, "false", "Whitelist",
        "When on, only players on the whitelist can join.",
    ),
    toggle(
        "minecraft_java_pvp", ServiceID.MINECRAFT_JAVA, "true", "Player fighting",
        "When off, players cannot hurt each other.",
    ),
    text(
        "minecraft_java_motd", ServiceID.MINECRAFT_JAVA, "A Minecraft Server", AppSetting.Validation.NAME,
        "Server message",
        "The line shown under the server name in the server list. Up to 59 letters, digits and simple punctuation.",
    ),
    choice(
        "minecraft_java_view_distance", ServiceID.MINECRAFT_JAVA, plain("6", "10", "12", "16", "24"), "10",
        "View distance",
        "How many chunks around a player the server sends. Higher uses more memory and processor.",
    ),
)

private val minecraftBedrock = listOf(
    choice(
        "minecraft_bedrock_difficulty", ServiceID.MINECRAFT_BEDROCK, difficulties, "easy", "Difficulty",
        DIFFICULTY_NOTE,
    ),
    choice("minecraft_bedrock_gamemode", ServiceID.MINECRAFT_BEDROCK, gameModes, "survival", "Game mode", MODE_NOTE),
    choice(
        "minecraft_bedrock_max_players", ServiceID.MINECRAFT_BEDROCK, players, "10", "Maximum players",
        PLAYERS_NOTE,
    ),
    toggle(
        "minecraft_bedrock_allow_cheats", ServiceID.MINECRAFT_BEDROCK, "false", "Allow cheats",
        "When on, operators can use commands such as changing the time or game mode.",
    ),
    toggle(
        "minecraft_bedrock_online_mode", ServiceID.MINECRAFT_BEDROCK, "true", "Verify accounts",
        "When on, players must sign in to Xbox Live. Turn it off only for a trusted network.",
    ),
    text(
        "minecraft_bedrock_server_name", ServiceID.MINECRAFT_BEDROCK, "Dedicated Server",
        AppSetting.Validation.NAME, "Server name",
        "The name shown in the server list. Up to 59 letters, digits and simple punctuation.",
    ),
)

private fun access(setting: AppSetting) = setting.copy(group = AppSetting.Group.ACCESS)

private val extraAccess = listOf(
    text(
        "vaultwarden_signups_domains", ServiceID.VAULTWARDEN, "example.com,example.org",
        AppSetting.Validation.HOST_LIST, "Allowed sign-up domains",
        "Only email addresses from these domains can register. Separate domains with commas. Leave empty to allow any.",
        AppSetting.Group.ACCESS,
    ),
    access(
        toggle(
            "vaultwarden_show_password_hint", ServiceID.VAULTWARDEN, "false", "Show password hints",
            "When on, the login page shows a master password hint to anyone who asks. Hints weaken a vault.",
        ),
    ),
    access(
        choice(
            "vaultwarden_org_creation", ServiceID.VAULTWARDEN, named("all" to "Everyone", "none" to "Nobody"), "all",
            "Who can create organizations", "Nobody blocks new organizations. Existing ones keep working.",
        ),
    ),
    toggle(
        "forgejo_disable_gravatar", ServiceID.FORGEJO, "false", "Disable Gravatar",
        "When on, avatars are never fetched from Gravatar.",
    ),
    toggle(
        "forgejo_keep_email_private", ServiceID.FORGEJO, "false", "Hide emails by default",
        "When on, new accounts keep their email address private.",
    ),
    toggle(
        "forgejo_push_to_create", ServiceID.FORGEJO, "false", "Create repositories by pushing",
        "When on, pushing to a repository that does not exist yet creates it.",
    ),
    choice(
        "nextcloud_body_limit", ServiceID.NEXTCLOUD,
        named(
            "1073741824" to "1 GB", "2147483648" to "2 GB", "4294967296" to "4 GB",
            "17179869184" to "16 GB", "0" to "No limit",
        ),
        "1073741824", "Request size limit",
        "The largest single request the web server accepts. Raise it together with the upload limit.",
    ),
)

internal val gameAndAccessSettings: List<AppSetting> = minecraftJava + minecraftBedrock + extraAccess

/** Maps changed app settings to compose env lines */
object AppSettingEnv {
    val JAVA = listOf(
        "DIFFICULTY" to "minecraft_java_difficulty", "MODE" to "minecraft_java_gamemode",
        "MAX_PLAYERS" to "minecraft_java_max_players", "ONLINE_MODE" to "minecraft_java_online_mode",
        "ENABLE_WHITELIST" to "minecraft_java_enable_whitelist", "PVP" to "minecraft_java_pvp",
        "MOTD" to "minecraft_java_motd", "VIEW_DISTANCE" to "minecraft_java_view_distance",
    )
    val BEDROCK = listOf(
        "DIFFICULTY" to "minecraft_bedrock_difficulty", "GAMEMODE" to "minecraft_bedrock_gamemode",
        "MAX_PLAYERS" to "minecraft_bedrock_max_players", "ALLOW_CHEATS" to "minecraft_bedrock_allow_cheats",
        "ONLINE_MODE" to "minecraft_bedrock_online_mode", "SERVER_NAME" to "minecraft_bedrock_server_name",
    )
    val VAULTWARDEN = listOf(
        "SIGNUPS_DOMAINS_WHITELIST" to "vaultwarden_signups_domains",
        "SHOW_PASSWORD_HINT" to "vaultwarden_show_password_hint",
        "ORG_CREATION_USERS" to "vaultwarden_org_creation",
    )
    val QDRANT = listOf(
        "QDRANT__LOG_LEVEL" to "qdrant_log_level",
        "QDRANT__TELEMETRY_DISABLED" to "qdrant_telemetry_disabled",
        "QDRANT__SERVICE__MAX_REQUEST_SIZE_MB" to "qdrant_max_request_mb",
        "QDRANT__SERVICE__ENABLE_CORS" to "qdrant_enable_cors",
        "QDRANT__STORAGE__PERFORMANCE__MAX_SEARCH_THREADS" to "qdrant_max_search_threads",
    )
    val FORGEJO = listOf(
        "FORGEJO__picture__DISABLE_GRAVATAR" to "forgejo_disable_gravatar",
        "FORGEJO__service__DEFAULT_KEEP_EMAIL_PRIVATE" to "forgejo_keep_email_private",
        "FORGEJO__repository__ENABLE_PUSH_CREATE_USER" to "forgejo_push_to_create",
    )

    /** One indented line per changed setting */
    fun lines(context: ServiceContext, table: List<Pair<String, String>>): List<String> =
        table.filter { (_, key) -> context.settings.isChanged(key) }
            .map { (variable, key) -> "      $variable: \"${context.settings.valueForKey(key)}\"" }

    /** The same lines, each led by a newline */
    fun leading(context: ServiceContext, table: List<Pair<String, String>>): String =
        lines(context, table).joinToString("") { "\n$it" }
}
