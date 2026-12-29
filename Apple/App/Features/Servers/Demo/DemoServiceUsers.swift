import AgentClient
import Foundation
import SwiftProtobuf

/// Made-up users of the demo servers' services
actor DemoServiceUsers {
    static let shared = DemoServiceUsers()
    private var stored: [String: [Gryonixnexusd_V1_ServiceUser]] = [:]

    func answer(_ path: String, _ request: Data, machine: DemoAgentMachine) throws -> Data {
        let method = String(path.split(separator: "/").last ?? "")
        if method == "GetUserCapabilities" {
            let asked = try Gryonixnexusd_V1_ServiceUsersRequest(serializedBytes: request)
            return Self.capabilities(asked.serviceID).demoPayload
        }
        let service = try Gryonixnexusd_V1_ServiceUsersRequest(serializedBytes: request).serviceID
        let key = "\(machine.id)|\(service)"
        var users = stored[key] ?? Self.seed(service)
        var list = Gryonixnexusd_V1_ServiceUserList()
        do {
            try Self.mutate(method, request, &users)
        } catch let refusal as DemoUsersRefusal {
            list.refusal = refusal.code
        }
        stored[key] = users
        list.users = users
        return list.demoPayload
    }

    private struct DemoUsersRefusal: Error { let code: String }

    private static let supportedServices: Set<String> = [
        "nextcloud", "vaultwarden", "immich", "jellyfin", "seafile", "forgejo", "gitlab", "open-webui",
        "photoprism", "mosquitto", "authelia", "psono", "passbolt", "litellm", "anythingllm",
        "crafty-controller", "minecraft-java", "minecraft-bedrock", "adguard-home", "pihole", "n8n",
        "headscale", "home-assistant",
    ]

    static func capabilities(_ serviceID: String) -> Gryonixnexusd_V1_UserCapabilities {
        guard supportedServices.contains(serviceID) else { return Gryonixnexusd_V1_UserCapabilities() }
        if let special = specialCapabilities[serviceID] { return special }
        var caps = Gryonixnexusd_V1_UserCapabilities()
        caps.supported = true
        caps.roles = ["admin", "user"]
        if serviceID == "immich" || serviceID == "seafile" {
            caps.needsEmail = true
            caps.userIDIsEmail = true
            caps.canSetEnabled = serviceID == "seafile"
        } else {
            caps.canSetEnabled = true
        }
        caps.canCreate = true
        caps.canDelete = true
        caps.canSetPassword = true
        caps.needsEmail = caps.needsEmail || ["forgejo", "gitlab", "authelia"].contains(serviceID)
        caps.canSetQuota = !["jellyfin", "forgejo", "gitlab", "photoprism", "authelia", "crafty-controller",
                             "home-assistant"].contains(serviceID)
        return caps
    }

    private static let specialCapabilities: [String: Gryonixnexusd_V1_UserCapabilities] = [
        "vaultwarden": caps(enabled: true, email: true),
        "mosquitto": caps(password: true),
        "psono": caps(roles: ["admin", "user"], enabled: true, email: true),
        "passbolt": caps(roles: ["admin", "user"], delete: false, email: true),
        "litellm": caps(roles: ["admin", "user", "viewer"]),
        "anythingllm": caps(roles: ["admin", "manager", "default"], password: true, enabled: true),
        "minecraft-java": caps(roles: ["operator", "player"]),
        "minecraft-bedrock": caps(),
        "adguard-home": caps(password: true),
        "pihole": caps(create: false, delete: false, password: true),
        "n8n": caps(email: true),
        "headscale": caps(),
        "open-webui": caps(roles: ["admin", "user", "pending"], password: true, email: true),
        "photoprism": caps(roles: ["admin", "guest"], password: true, enabled: true),
    ]

    private static func caps(roles: [String] = [], create: Bool = true, delete: Bool = true,
                             password: Bool = false, enabled: Bool = false,
                             email: Bool = false) -> Gryonixnexusd_V1_UserCapabilities {
        var caps = Gryonixnexusd_V1_UserCapabilities()
        caps.supported = true
        caps.roles = roles
        caps.canCreate = create
        caps.canDelete = delete
        caps.canSetPassword = password
        caps.canSetEnabled = enabled
        caps.needsEmail = email
        caps.userIDIsEmail = email
        return caps
    }

    private static let gigabyte: Int64 = 1 << 30
    private static let megabyte: Int64 = 1 << 20

    private static func person(_ login: String, _ name: String, _ email: String, role: String = "user",
                               enabled: Bool = true, quotaGB: Int64 = 0, usedMB: Int64 = 0,
                               isSelf: Bool = false) -> Gryonixnexusd_V1_ServiceUser {
        var user = Gryonixnexusd_V1_ServiceUser()
        user.id = login
        user.login = login
        user.displayName = name
        user.email = email
        user.role = role
        user.enabled = enabled
        user.quotaBytes = quotaGB * gigabyte
        user.usedBytes = usedMB * megabyte
        user.isSelf = isSelf
        return user
    }

    private static func seed(_ service: String) -> [Gryonixnexusd_V1_ServiceUser] {
        switch service {
        case "vaultwarden": return vaultwardenSeed
        case "immich": return immichSeed
        case "jellyfin": return jellyfinSeed
        case "seafile": return seafileSeed
        case "forgejo": return forgejoSeed
        case "gitlab": return gitlabSeed
        case "open-webui": return openWebUISeed
        case "photoprism": return photoprismSeed
        case "home-assistant": return homeAssistantSeed
        case "headscale": return headscaleSeed
        case "n8n": return n8nSeed
        case "pihole": return piholeSeed
        case "adguard-home": return adguardSeed
        case "minecraft-bedrock": return minecraftBedrockSeed
        case "minecraft-java": return minecraftJavaSeed
        case "crafty-controller": return craftySeed
        case "anythingllm": return anythingllmSeed
        case "litellm": return litellmSeed
        case "passbolt": return passboltSeed
        case "psono": return psonoSeed
        case "authelia": return autheliaSeed
        case "mosquitto": return mosquittoSeed
        default: return nextcloudSeed
        }
    }

    private static var vaultwardenSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna", "anna@example.org"),
            person("boris@example.org", "Boris", "boris@example.org", enabled: false),
            person("clara@example.org", "", "clara@example.org"),
            person("family@example.com", "Family", "family@example.com")
        ]
    }

    private static var forgejoSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", "anna@example.org"),
            person("boris", "Boris", "boris@example.org", enabled: false),
            person("clara", "", "clara@example.org"),
            person("operator", "", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var gitlabSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", "anna@example.org"),
            person("boris", "Boris", "boris@example.org", enabled: false),
            person("clara", "Clara", "clara@example.org"),
            person("root", "Administrator", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var openWebUISeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna", "anna@example.org"),
            person("boris@example.org", "Boris", "boris@example.org", role: "pending"),
            person("clara@example.org", "Clara", "clara@example.org"),
            person("operator@example.org", "Operator", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var photoprismSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", "anna@example.org", role: "guest"),
            person("boris", "Boris", "", role: "guest", enabled: false),
            person("family", "Family", "family@example.com", role: "guest"),
            person("operator", "Operator", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var mosquittoSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "", ""),
            person("garden-sensors", "", ""),
            person("homeassistant", "", "", isSelf: true),
            person("zigbee2mqtt", "", "", isSelf: true)
        ]
    }

    private static var autheliaSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", "anna@example.org"),
            person("boris", "Boris", "boris@example.org", enabled: false),
            person("clara", "Clara", "clara@example.org"),
            person("operator", "operator", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var psonoSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "", "anna@example.org"),
            person("boris@example.org", "", "boris@example.org", enabled: false),
            person("family@example.com", "", "family@example.com"),
            person("operator@example.org", "", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var passboltSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna Example", "anna@example.org"),
            person("boris@example.org", "Boris Example", "boris@example.org"),
            person("family@example.com", "Family", "family@example.com"),
            person("operator@example.org", "Operator Admin", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var litellmSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "", "anna@example.org"),
            person("boris", "", "", role: "viewer"),
            person("family", "", "family@example.com"),
            person("operator", "", "operator@example.org", role: "admin")
        ]
    }

    private static var anythingllmSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "", "", role: "default"),
            person("boris", "", "", role: "manager", enabled: false),
            person("clara", "", "", role: "default"),
            person("operator", "", "", role: "admin", isSelf: true)
        ]
    }

    private static var craftySeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("admin", "", "admin@example.org", role: "admin", isSelf: true),
            person("anna", "", "anna@example.org"),
            person("boris", "", "", enabled: false),
            person("kids", "", "")
        ]
    }

    private static var minecraftJavaSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("Anna_Builds", "", "", role: "player"),
            person("BorisMines", "", "", role: "player"),
            person("Kid_Creeper", "", "", role: "player"),
            person("Operator", "", "", role: "operator")
        ]
    }

    private static var minecraftBedrockSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("AnnaPlays", "", "", role: ""),
            person("BorisPlays", "", "", role: ""),
            person("KidCreeper", "", "", role: "")
        ]
    }

    private static var adguardSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "", "", role: ""),
            person("operator", "", "", role: ""),
            person("tv-room", "", "", role: "")
        ]
    }

    private static var piholeSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("admin", "", "", role: "", isSelf: true)
        ]
    }

    private static var n8nSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna Example", "anna@example.org"),
            person("boris@example.org", "", "boris@example.org"),
            person("family@example.com", "Family", "family@example.com"),
            person("operator@example.org", "Operator Admin", "operator@example.org", role: "admin", isSelf: true)
        ]
    }

    private static var headscaleSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "", "", role: ""),
            person("boris", "", "", role: ""),
            person("family.phones", "", "", role: "")
        ]
    }

    private static var homeAssistantSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", ""),
            person("boris", "Boris", "", enabled: false),
            person("tablet", "Kitchen tablet", ""),
            person("operator", "Operator", "", role: "admin", isSelf: true)
        ]
    }

    private static var seafileSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna", "anna@example.org", quotaGB: 5, usedMB: 1900),
            person("boris@example.org", "Boris", "boris@example.org", enabled: false, quotaGB: 2, usedMB: 2000),
            person("family@example.com", "Family", "family@example.com", quotaGB: 50, usedMB: 8200),
            person("operator@example.org", "Operator", "operator@example.org", role: "admin", usedMB: 64, isSelf: true)
        ]
    }

    private static var jellyfinSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "anna", ""),
            person("boris", "boris", "", enabled: false),
            person("kids", "kids", ""),
            person("operator", "operator", "", role: "admin", isSelf: true)
        ]
    }

    private static var immichSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna@example.org", "Anna", "anna@example.org", quotaGB: 10, usedMB: 3200),
            person("boris@example.org", "Boris", "boris@example.org", usedMB: 540),
            person("clara@example.org", "Clara", "clara@example.org", quotaGB: 5, usedMB: 4800),
            person("operator@example.org", "Operator", "operator@example.org", role: "admin", usedMB: 120, isSelf: true)
        ]
    }

    private static var nextcloudSeed: [Gryonixnexusd_V1_ServiceUser] {
        [
            person("anna", "Anna", "anna@example.org", quotaGB: 5, usedMB: 1200),
            person("boris", "Boris", "boris@example.org", enabled: false, quotaGB: 10, usedMB: 9400),
            person("clara", "Clara", "clara@example.org", quotaGB: 2, usedMB: 300),
            person("family", "Family photos", "family@example.com", quotaGB: 50, usedMB: 21000),
            person("guest", "Guest", "", usedMB: 12),
            person("operator", "Operator", "operator@example.org", role: "admin", usedMB: 48, isSelf: true)
        ]
    }

    private static func mutate(_ method: String, _ request: Data,
                               _ users: inout [Gryonixnexusd_V1_ServiceUser]) throws {
        switch method {
        case "CreateServiceUser":
            let asked = try Gryonixnexusd_V1_CreateServiceUserRequest(serializedBytes: request)
            guard asked.password.count >= 8 || !capabilities(asked.serviceID).canSetPassword else { throw DemoUsersRefusal(code: "invalid_password") }
            users.append(person(asked.login, asked.displayName, asked.email, role: asked.role,
                                quotaGB: asked.quotaBytes / gigabyte))
            users.sort { $0.login < $1.login }
        case "DeleteServiceUser":
            let asked = try Gryonixnexusd_V1_ServiceUserTarget(serializedBytes: request)
            try edit(asked.userID, &users, protectSelf: true) { _ in }
            users.removeAll { $0.id == asked.userID }
        case "SetServiceUserRole":
            let asked = try Gryonixnexusd_V1_SetServiceUserRoleRequest(serializedBytes: request)
            try edit(asked.userID, &users, protectSelf: asked.role != "admin") { $0.role = asked.role }
        case "SetServiceUserEnabled":
            let asked = try Gryonixnexusd_V1_SetServiceUserEnabledRequest(serializedBytes: request)
            try edit(asked.userID, &users, protectSelf: !asked.enabled) { $0.enabled = asked.enabled }
        case "SetServiceUserQuota":
            let asked = try Gryonixnexusd_V1_SetServiceUserQuotaRequest(serializedBytes: request)
            try edit(asked.userID, &users, protectSelf: false) { $0.quotaBytes = asked.quotaBytes }
        case "SetServiceUserPassword":
            let asked = try Gryonixnexusd_V1_SetServiceUserPasswordRequest(serializedBytes: request)
            guard asked.password.count >= 8 else { throw DemoUsersRefusal(code: "invalid_password") }
        default:
            break
        }
    }

    private static func edit(_ id: String, _ users: inout [Gryonixnexusd_V1_ServiceUser], protectSelf: Bool,
                             _ change: (inout Gryonixnexusd_V1_ServiceUser) -> Void) throws {
        guard let index = users.firstIndex(where: { $0.id == id }) else { throw DemoUsersRefusal(code: "unknown_user") }
        if protectSelf && users[index].isSelf { throw DemoUsersRefusal(code: "cannot_remove_admin") }
        change(&users[index])
    }
}
