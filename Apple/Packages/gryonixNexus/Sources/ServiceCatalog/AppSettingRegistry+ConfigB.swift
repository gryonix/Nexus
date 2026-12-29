import Foundation

/// Settings stored in Headscale's and Authelia's own config files.
extension AppSettingRegistry {
    static let configB: [AppSetting] = headscaleConfig + autheliaConfig

    private static func file(_ key: String, _ service: ServiceID, _ kind: AppSetting.Kind, _ def: String,
                             _ title: String, _ note: String) -> AppSetting {
        AppSetting(key: key, service: service, group: .configFile, kind: kind, defaultValue: def,
                   title: title, note: note, needsRestart: true)
    }

    private static func named(_ pairs: [(String, String)]) -> AppSetting.Kind {
        .choice(pairs.map { AppSetting.Choice(value: $0.0, title: $0.1) })
    }

    private static let logLevels: [(String, String)] = [
        ("error", "Errors only"), ("warn", "Warnings"), ("info", "Normal"), ("debug", "Debug")
    ]

    private static let headscaleConfig: [AppSetting] = [
        file("headscale_log_level", .headscale, named(logLevels), "info", "Log detail",
             "How much Headscale writes to its log."),
        file("headscale_magic_dns", .headscale, .toggle, "true", "MagicDNS",
             "Lets devices reach each other by name inside the mesh."),
        file("headscale_node_expiry", .headscale,
             named([("0", "Never"), ("30d", "30 days"), ("90d", "90 days"), ("180d", "180 days"), ("365d", "1 year")]),
             "0", "Device key lifetime", "How long a device stays signed in before it must sign in again."),
        file("headscale_ephemeral_timeout", .headscale,
             named([("5m", "5 minutes"), ("30m", "30 minutes"), ("1h", "1 hour"), ("24h", "24 hours")]),
             "30m", "Temporary device timeout",
             "How long an inactive temporary device is kept before it is removed."),
        file("headscale_ip_allocation", .headscale,
             named([("sequential", "In order"), ("random", "Random")]), "sequential", "Address assignment",
             "Whether new devices get the next free mesh address or a random one."),
        file("headscale_taildrop", .headscale, .toggle, "true", "File sharing",
             "Lets devices in the mesh send files to each other.")
    ]

    private static let autheliaConfig: [AppSetting] = [
        file("authelia_theme", .authelia,
             named([("light", "Light"), ("dark", "Dark"), ("grey", "Grey"), ("auto", "Automatic")]), "light",
             "Sign-in page theme", "The colours of the sign-in page."),
        file("authelia_log_level", .authelia, named(logLevels), "info", "Log detail",
             "How much the sign-in portal writes to its log."),
        file("authelia_session_expiration", .authelia,
             named([("1h", "1 hour"), ("4h", "4 hours"), ("12h", "12 hours"), ("1d", "1 day")]), "1h",
             "Session length", "How long a sign-in lasts before the password is asked again."),
        file("authelia_session_inactivity", .authelia,
             named([("5m", "5 minutes"), ("15m", "15 minutes"), ("30m", "30 minutes"), ("1h", "1 hour")]), "5m",
             "Idle sign-out", "Sign out after this long without activity."),
        file("authelia_remember_me", .authelia,
             named([("-1", "Off"), ("1w", "1 week"), ("1M", "1 month"), ("3M", "3 months")]), "1M",
             "Remember me", "How long \"remember me\" keeps a person signed in."),
        file("authelia_max_retries", .authelia,
             named([("3", "3"), ("5", "5"), ("10", "10")]), "3", "Failed attempts before a ban",
             "How many wrong passwords in a short time ban the account for a while."),
        file("authelia_ban_time", .authelia,
             named([("5m", "5 minutes"), ("15m", "15 minutes"), ("1h", "1 hour"), ("1d", "1 day")]), "5m",
             "Ban length", "How long an account is locked after too many wrong passwords.")
    ]
}
