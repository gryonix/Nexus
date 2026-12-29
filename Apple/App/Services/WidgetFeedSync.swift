import Foundation
import ServerControl
import VPNTunnel
#if os(iOS)
import WidgetKit
#endif

/// Lets the widgets read the relays on their own
@MainActor
enum WidgetFeedSync {
    /// Writes relays, this phone's token and secret, and known servers
    static func sync(deployments: [Deployment]? = nil) {
        let fleet = deployments ?? ((try? FileDeploymentStore().load()) ?? [])
        let byID = Dictionary(fleet.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var targets: [String: WidgetFeedConfig.Target] = [:]
        for (serverID, target) in RelayServers.all() {
            guard let deployment = byID[target.deploymentID] else { continue }
            let host = target.host ?? deployment.servicesHost
            targets[serverID] = .init(deploymentID: deployment.id, name: deployment.name,
                                      machine: deployment.widgetMachine(for: host),
                                      machineLabels: deployment.widgetMachineLabels,
                                      key: RelayServers.widgetKey(of: serverID))
        }
        let relays = PushRelays.known
        let token = PushRegistration.shared.token
        let secret = DevicePushProof.secret
        let feed = WidgetFeed()
        let before = feed.read()
        feed.update { config in
            config.relays = relays
            config.deviceToken = token
            config.deviceSecret = secret
            config.targets = targets
            if before?.deviceToken != token || before?.relays != relays { config.widgetTokenSent = false }
        }
        Task.detached(priority: .utility) { await feed.registerWidgetToken(await currentWidgetToken()) }
    }

    /// WidgetKit's token, if the widgets already got one
    private nonisolated static func currentWidgetToken() async -> String? {
        #if os(iOS)
        if #available(iOS 26.0, *), let info = await WidgetCenter.shared.currentPushInfo {
            return info.token.map { String(format: "%02x", $0) }.joined()
        }
        #endif
        return nil
    }
}
