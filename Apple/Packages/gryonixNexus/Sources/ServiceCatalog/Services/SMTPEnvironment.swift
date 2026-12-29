/// Compose environment lines for a service's outgoing mail.
struct SMTPNames {
    let service: String
    let fixed: [(String, String)]
    let host: String
    let port: String
    let security: String
    let securityValues: [String]
    let username: String
    let password: String
    let from: String
}

enum SMTPEnvironment {
    /// Environment lines; empty without a host
    static func lines(_ context: ServiceContext, _ names: SMTPNames) -> String {
        func setting(_ name: String) -> String {
            context.settings.value(forKey: "\(names.service)_smtp_\(name)")
        }
        let host = setting("host")
        guard !host.isEmpty else { return "" }
        var out = names.fixed.map { line($0.0, $0.1) }.joined()
        out += line(names.host, host)
        out += line(names.port, setting("port"))
        out += line(names.security, names.securityValues[securityIndex(setting("security"))])
        if !setting("from").isEmpty { out += line(names.from, setting("from")) }
        if !setting("username").isEmpty {
            out += line(names.username, setting("username"))
            out += "\n      \(names.password): ${SMTP_PASSWORD:-}"
        }
        return out
    }

    private static func line(_ name: String, _ value: String) -> String {
        "\n      \(name): \"\(value)\""
    }

    private static func securityIndex(_ value: String) -> Int {
        switch value {
        case "ssl": return 1
        case "none": return 2
        default: return 0
        }
    }
}
