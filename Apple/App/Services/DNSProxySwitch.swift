#if os(macOS)
@preconcurrency import NetworkExtension
import VPNProfile

/// Turns the Mac's DNS-through-the-server proxy on and off
@MainActor
enum DNSProxySwitch {
    /// Only release builds carry the system extension
    static var isAvailable: Bool { MacTunnelPackaging.usesSystemExtension }

    /// The address the proxy uses now, nil when off
    static func activeAddress() async -> String? {
        let manager = NEDNSProxyManager.shared()
        guard (try? await manager.loadFromPreferences()) != nil, manager.isEnabled else { return nil }
        return manager.providerProtocol?.providerConfiguration?[DNSProxyKeys.dohURL] as? String
    }

    static func turnOn(address: String, serverName: String) async throws {
        try await SystemExtensionActivator.shared.activate()
        let manager = NEDNSProxyManager.shared()
        try await manager.loadFromPreferences()
        let proto = NEDNSProxyProviderProtocol()
        proto.providerBundleIdentifier = MacTunnelPackaging.systemExtensionID
        proto.serverAddress = URL(string: address)?.host ?? address
        proto.providerConfiguration = [DNSProxyKeys.dohURL: address]
        manager.providerProtocol = proto
        manager.localizedDescription = "\(serverName) DNS"
        manager.isEnabled = true
        try await manager.saveToPreferences()
    }

    static func turnOff() async throws {
        let manager = NEDNSProxyManager.shared()
        try await manager.loadFromPreferences()
        try await manager.removeFromPreferences()
    }
}
#endif
