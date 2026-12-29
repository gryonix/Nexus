import ServerControl
import SwiftUI

/// Terminal, updates and reboot in a card's menu
struct ServerQuickActionsMenu: View {
    let deployment: Deployment
    let reachable: Bool
    let run: (UUID, ServerQuickAction) -> Void

    var body: some View {
        Group {
            Button { run(deployment.id, .terminal) } label: {
                Label("Terminal", systemImage: "terminal")
            }
            Button { run(deployment.id, .updates) } label: {
                Label("Updates", systemImage: "arrow.down.circle")
            }
            reboot
        }
        .disabled(!reachable)
    }

    @ViewBuilder
    private var reboot: some View {
        if deployment.nodes.count > 1 {
            Menu {
                ForEach(deployment.nodes, id: \.sshHost) { node in
                    rebootButton(node, title: DashboardViewModel.rebootTitle(for: node, in: deployment))
                }
            } label: {
                Label("Reboot", systemImage: "power")
            }
        } else if let node = deployment.nodes.first {
            rebootButton(node, title: UIL10n.string("Reboot"))
        }
    }

    private func rebootButton(_ node: DeploymentNode, title: String) -> some View {
        Button(role: .destructive) { run(deployment.id, .reboot(node.sshHost)) } label: {
            Label(title, systemImage: "power")
        }
        .dangerTint()
    }
}
