import Foundation
import ServerControl

/// Which saved server and machine each relay id belongs to
enum RelayServers {
    private static let key = "push.relayServers"
    private static let widgetKeysKey = "push.widgetKeys"

    /// The key a server seals its widget summaries with
    static func rememberWidgetKey(_ widgetKey: String, of serverID: String, in defaults: UserDefaults = .standard) {
        guard !serverID.isEmpty, !widgetKey.isEmpty else { return }
        var keys = defaults.dictionary(forKey: widgetKeysKey) as? [String: String] ?? [:]
        guard keys[serverID] != widgetKey else { return }
        keys[serverID] = widgetKey
        defaults.set(keys, forKey: widgetKeysKey)
        Task { @MainActor in WidgetFeedSync.sync() }
    }

    static func widgetKey(of serverID: String, in defaults: UserDefaults = .standard) -> String? {
        (defaults.dictionary(forKey: widgetKeysKey) as? [String: String])?[serverID]
    }

    static func remember(_ serverID: String, as deploymentID: UUID, host: SSHHostID,
                         in defaults: UserDefaults = .standard) {
        guard !serverID.isEmpty else { return }
        let value = "\(deploymentID.uuidString)|\(hostKey(host))"
        var known = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        guard known[serverID] != value else { return }
        known[serverID] = value
        defaults.set(known, forKey: key)
        Task { @MainActor in WidgetFeedSync.sync() }
    }

    static func deploymentID(of serverID: String, in defaults: UserDefaults = .standard) -> UUID? {
        target(of: serverID, in: defaults)?.deploymentID
    }

    static func target(of serverID: String, in defaults: UserDefaults = .standard)
        -> (deploymentID: UUID, host: SSHHostID?)? {
        guard let value = (defaults.dictionary(forKey: key) as? [String: String])?[serverID] else { return nil }
        let parts = value.split(separator: "|", maxSplits: 1).map(String.init)
        guard let id = parts.first.flatMap(UUID.init(uuidString:)) else { return nil }
        return (id, parts.count > 1 ? host(parsing: parts[1]) : nil)
    }

    /// Every relay server ID the app has resolved
    static func all(in defaults: UserDefaults = .standard) -> [String: (deploymentID: UUID, host: SSHHostID?)] {
        let known = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        return known.keys.reduce(into: [:]) { result, serverID in
            if let target = target(of: serverID, in: defaults) { result[serverID] = target }
        }
    }

    static func hostKey(_ host: SSHHostID) -> String {
        switch host.kind {
        case .slot(let slot): return slot.rawValue
        case .node(let id): return "node:\(id.uuidString)"
        }
    }

    static func host(parsing key: String) -> SSHHostID? {
        if let slot = DeploymentNode.LegacySlot(rawValue: key) { return SSHHostID(kind: .slot(slot)) }
        return key.hasPrefix("node:") ? UUID(uuidString: String(key.dropFirst(5))).map(SSHHostID.node) : nil
    }
}
