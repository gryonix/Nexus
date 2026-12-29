import Foundation
import ServerControl
import VPNTunnel

/// A server's quiet summary push, turned into widget readings
enum WidgetPush {
    static let kind = WidgetSummary.kind

    /// True when the snapshot took new readings
    static func received(_ userInfo: [AnyHashable: Any]) -> Bool {
        guard let gnx = userInfo["gnx"] as? [String: Any], gnx["kind"] as? String == kind,
              let serverID = gnx["server_id"] as? String,
              let target = RelayServers.target(of: serverID),
              let fleet = try? FileDeploymentStore().load(),
              let deployment = fleet.first(where: { $0.id == target.deploymentID })
        else { return false }
        FleetSnapshotStore().keepServers(Set(fleet.map(\.id)))
        let host = target.host ?? deployment.servicesHost
        let written = FleetSnapshotStore().updateServer(id: deployment.id, name: deployment.name) { server in
            server.expectMachines(deployment.widgetMachineLabels)
            WidgetSummary.apply(gnx, at: WidgetSummary.date(of: gnx), machine: deployment.widgetMachine(for: host),
                                to: &server)
        }
        if written { WidgetRefresh.reload() }
        return written
    }
}

extension Deployment {
    /// Which of the deployment's machines a host is, for widgets
    func widgetMachine(for host: SSHHostID) -> WidgetSummary.Machine {
        WidgetSummary.Machine(label: metricsMachineLabel(for: host) ?? name, isServicesMachine: host == servicesHost)
    }
}
