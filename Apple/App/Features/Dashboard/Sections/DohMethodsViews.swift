import SwiftUI
#if os(iOS)
import UIKit
#endif

/// This device's name, the default ClientID
enum DohDeviceName {
    @MainActor static var thisDevice: String {
        #if os(macOS)
        Host.current().localizedName ?? "Mac"
        #elseif os(iOS)
        UIDevice.current.name
        #else
        "Apple TV"
        #endif
    }
}

/// Profile versus the Mac's DNS proxy, and the device name
struct DohMethodsExplained: View {
    @State var isOpen = false

    var body: some View {
        #if os(macOS)
        DisclosureGroup("Profile or DNS through the app?", isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: 8) {
                point("DNS profile",
                      "Built into the system, needs no app running. Works on iPhone, iPad and Mac. While another VPN is on (NordVPN and the like), the system sends DNS to that VPN instead, and the profile is skipped.")
                point("DNS through the app (Mac)",
                      "Nexus's system extension catches every DNS query on this Mac and sends it to your server over HTTPS, even while another VPN is on. If the server does not answer, the query goes to the usual DNS so the internet keeps working.")
                deviceName
            }
            .font(.caption)
            .padding(.top, 4)
        }
        .font(.callout)
        #else
        deviceName.font(.caption)
        #endif
    }

    private var deviceName: some View {
        point("Device name",
              "AdGuard Home shows this name in its query log, so each device's queries can be told apart.")
    }

    private func point(_ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).bold()
            Text(text).foregroundStyle(.secondary)
        }
    }
}

#if os(macOS)
/// Sends this Mac's DNS through the server, past any VPN
struct MacDNSProxyToggle: View {
    let address: String
    let serverName: String
    @State private var isOn = false
    @State private var busy = false
    @State private var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Send this Mac's DNS through the server", isOn: Binding(get: { isOn }, set: { flip($0) }))
                .disabled(busy || !DNSProxySwitch.isAvailable)
            if !DNSProxySwitch.isAvailable {
                Text("Available in the release build of Nexus.").font(.caption).foregroundStyle(.secondary)
            } else if let note {
                Text(note).font(.caption).foregroundStyle(.secondary)
            }
        }
        .task(id: address) { await follow() }
    }

    /// Reads the state, moving a running proxy along
    private func follow() async {
        let active = await DNSProxySwitch.activeAddress()
        isOn = active != nil
        if let active, active != address {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            try? await DNSProxySwitch.turnOn(address: address, serverName: serverName)
        }
    }

    private func flip(_ wanted: Bool) {
        busy = true
        Task {
            do {
                if wanted {
                    try await DNSProxySwitch.turnOn(address: address, serverName: serverName)
                } else {
                    try await DNSProxySwitch.turnOff()
                }
                isOn = wanted
                note = nil
            } catch {
                note = error.localizedDescription
            }
            busy = false
        }
    }
}
#endif
