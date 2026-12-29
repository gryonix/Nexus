import AgentClient
import AgentControl
import Foundation
import ServerControl
import ServiceCatalog

extension DashboardViewModel {
    /// The DNS filters that offer DNS over HTTPS
    static let dohServices: [ServiceID: String] = [.adguardHome: "adguard_doh", .pihole: "pihole_doh"]

    /// Whether the user turned DNS over HTTPS on here
    func wantsDoh(_ service: ServiceID) -> Bool {
        guard let key = Self.dohServices[service], let setting = AppSettingRegistry.setting(key: key) else { return false }
        return deployment.serviceSettings.value(of: setting) == "true"
    }

    /// Marks DoH on when the server already serves it
    func adoptServerDoh(_ service: ServiceID) async -> Deployment? {
        guard let key = Self.dohServices[service], let setting = AppSettingRegistry.setting(key: key),
              deployment.serviceSettings.value(of: setting) != "true" else { return nil }
        let address: String?
        do { address = try await dohAddress(of: service) } catch { return nil }
        guard address != nil else { return nil }
        var changed = deployment
        changed.serviceSettings.set(setting, to: "true")
        replaceDeployment(changed)
        return changed
    }

    /// The live secret address, or nil while it is off
    func dohAddress(of service: ServiceID) async throws -> String? {
        guard #available(macOS 15.0, *) else {
            throw ServerControlError.notConfigured(UIL10n.string("This needs a newer system."))
        }
        let runner = try await session()
        let client = try await AgentConnection.client(deployment: deployment, runner: runner,
                                                      host: agentHost(for: service))
        let url = try await agentGate.withSlot { try await client.getDohAddress(service: service.rawValue) }
        return url.isEmpty ? nil : url
    }
}
