#if os(macOS)
import ServerControl
import SwiftUI

/// One server in a window of its own
struct ServerWindow: View {
    let deploymentID: UUID
    @StateObject private var servers = ServerListViewModel()

    var body: some View {
        NavigationStack {
            if let deployment = servers.deployments.first(where: { $0.id == deploymentID }) {
                DashboardView(deployment: deployment, onUpdate: { servers.upsert($0) },
                              onDelete: { servers.delete($0) })
            } else {
                ContentUnavailableView("This server is no longer on the list.", systemImage: "server.rack")
            }
        }
        .frame(minWidth: 520, minHeight: 480)
        .task { servers.load() }
    }
}

/// "Open in New Window" for a server
struct OpenServerWindowButton: View {
    let deploymentID: UUID
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            openWindow(value: deploymentID)
        } label: {
            Label("Open in New Window", systemImage: "macwindow.badge.plus")
        }
    }
}
#endif
