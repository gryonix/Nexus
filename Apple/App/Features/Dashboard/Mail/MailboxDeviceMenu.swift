import ServerControl
import ServiceCatalog
import SwiftUI

/// Adds a mailbox to this device
struct MailboxDeviceMenu: View {
    let address: String
    let deployment: Deployment
    let onNote: (String) -> Void
    @State private var busy = false
    @State private var showsExchange = false

    private var host: String { "mail.\(deployment.domain)" }
    private var hasGroupware: Bool { deployment.services.contains(.mailcow) }

    var body: some View {
        Menu {
            Button("Add mail to this device", systemImage: "envelope.badge") {
                install(.imap(withGroupware: hasGroupware))
            }
            if hasGroupware {
                Button("Add as Exchange (ActiveSync)", systemImage: "arrow.triangle.2.circlepath") {
                    showsExchange = true
                }
            }
        } label: {
            Label("Add to this device", systemImage: "person.crop.circle.badge.plus")
                .labelStyle(.iconOnly)
        }
        .glassIconButtonStyle()
        .disabled(busy)
        .paneSheet(isPresented: $showsExchange) {
            ExchangeSetupSheet(address: address, host: host) { install(.exchange) }
        }
    }

    private func install(_ kind: MailProfile.Kind) {
        guard let profile = MailProfile.mobileconfig(address: address, host: host, kind: kind) else { return }
        busy = true
        Task {
            do {
                let step = try await ProfileInstaller.install(profile, fileName: MailProfile.fileName(address: address, kind: kind))
                onNote(step == .openSettings
                    ? UIL10n.string("Open Settings, tap Profile Downloaded and install it. It asks for the mailbox password once.")
                    : UIL10n.string("Confirm the install in the prompt. It asks for the mailbox password once."))
            } catch {
                onNote(error.localizedDescription)
            }
            busy = false
        }
    }
}
