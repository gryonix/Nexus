package com.skaymer.gryonixnexus.catalog

private fun file(
    key: String, service: ServiceID, kind: AppSetting.Kind, default: String, title: String, note: String,
) = AppSetting(key, service, AppSetting.Group.CONFIG_FILE, kind, default, title, note, needsRestart = true)

private fun named(vararg pairs: Pair<String, String>) =
    AppSetting.Kind.Choices(pairs.map { AppSetting.Choice(it.first, it.second) })

private val logLevels = arrayOf("error" to "Errors only", "warn" to "Warnings", "info" to "Normal", "debug" to "Debug")

private val headscaleConfig = listOf(
    file(
        "headscale_log_level", ServiceID.HEADSCALE, named(*logLevels), "info", "Log detail",
        "How much Headscale writes to its log.",
    ),
    file(
        "headscale_magic_dns", ServiceID.HEADSCALE, AppSetting.Kind.Toggle, "true", "MagicDNS",
        "Lets devices reach each other by name inside the mesh.",
    ),
    file(
        "headscale_node_expiry", ServiceID.HEADSCALE,
        named("0" to "Never", "30d" to "30 days", "90d" to "90 days", "180d" to "180 days", "365d" to "1 year"),
        "0", "Device key lifetime", "How long a device stays signed in before it must sign in again.",
    ),
    file(
        "headscale_ephemeral_timeout", ServiceID.HEADSCALE,
        named("5m" to "5 minutes", "30m" to "30 minutes", "1h" to "1 hour", "24h" to "24 hours"),
        "30m", "Temporary device timeout", "How long an inactive temporary device is kept before it is removed.",
    ),
    file(
        "headscale_ip_allocation", ServiceID.HEADSCALE, named("sequential" to "In order", "random" to "Random"),
        "sequential", "Address assignment", "Whether new devices get the next free mesh address or a random one.",
    ),
    file(
        "headscale_taildrop", ServiceID.HEADSCALE, AppSetting.Kind.Toggle, "true", "File sharing",
        "Lets devices in the mesh send files to each other.",
    ),
)

private val autheliaConfig = listOf(
    file(
        "authelia_theme", ServiceID.AUTHELIA,
        named("light" to "Light", "dark" to "Dark", "grey" to "Grey", "auto" to "Automatic"), "light",
        "Sign-in page theme", "The colours of the sign-in page.",
    ),
    file(
        "authelia_log_level", ServiceID.AUTHELIA, named(*logLevels), "info", "Log detail",
        "How much the sign-in portal writes to its log.",
    ),
    file(
        "authelia_session_expiration", ServiceID.AUTHELIA,
        named("1h" to "1 hour", "4h" to "4 hours", "12h" to "12 hours", "1d" to "1 day"), "1h",
        "Session length", "How long a sign-in lasts before the password is asked again.",
    ),
    file(
        "authelia_session_inactivity", ServiceID.AUTHELIA,
        named("5m" to "5 minutes", "15m" to "15 minutes", "30m" to "30 minutes", "1h" to "1 hour"), "5m",
        "Idle sign-out", "Sign out after this long without activity.",
    ),
    file(
        "authelia_remember_me", ServiceID.AUTHELIA,
        named("-1" to "Off", "1w" to "1 week", "1M" to "1 month", "3M" to "3 months"), "1M",
        "Remember me", "How long \"remember me\" keeps a person signed in.",
    ),
    file(
        "authelia_max_retries", ServiceID.AUTHELIA, named("3" to "3", "5" to "5", "10" to "10"), "3",
        "Failed attempts before a ban", "How many wrong passwords in a short time ban the account for a while.",
    ),
    file(
        "authelia_ban_time", ServiceID.AUTHELIA,
        named("5m" to "5 minutes", "15m" to "15 minutes", "1h" to "1 hour", "1d" to "1 day"), "5m",
        "Ban length", "How long an account is locked after too many wrong passwords.",
    ),
)

internal val configFileSettingsB: List<AppSetting> = headscaleConfig + autheliaConfig
