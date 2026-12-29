import AgentClient
import ServerControl
import ServiceCatalog
import SwiftUI

/// Quantum-safe SSH as one Security row
struct PostQuantumRow: View {
    var viewModel: DashboardViewModel
    @Binding var route: SecurityRoute?

    var body: some View {
        SecurityRow(title: "Post-quantum encryption", systemImage: "atom",
                    tint: isOn ? .green : .secondary,
                    caption: "SSH, panels and VPN",
                    status: isOn ? nil : "Off for SSH",
                    refreshLabel: "Read post-quantum encryption again",
                    showsRefresh: false,
                    refresh: { },
                    open: { route = .postQuantum }) {
            SecuritySwitch(isOn: isOn) { viewModel.setPostQuantumSSH($0) }
        }
    }

    private var isOn: Bool { viewModel.deployment.isPostQuantumSSHOn }
}

/// Quantum-safe channels on this server, and their switches
struct PostQuantumView: View {
    var viewModel: DashboardViewModel
    @State private var asking: Bool?
    @State private var working = false
    @State private var state: Gryonixnexusd_V1_PostQuantumState?
    @State private var loaded = false

    var body: some View {
        Form {
            Section {
                Toggle("Quantum-safe key exchange", isOn: Binding(
                    get: { viewModel.deployment.isPostQuantumSSHOn },
                    set: { viewModel.setPostQuantumSSH($0) }))
            } header: {
                Text("SSH connection from this app")
            } footer: {
                Text("Everything this app reads from the server goes through SSH. With this on, the app offers a hybrid exchange (ML-KEM or sntrup761 together with X25519) first, so a recording of the traffic cannot be opened later by a quantum computer. The server needs OpenSSH 9.0 or newer; older ones keep the classical exchange. Turn it off only if this server or its network refuses the connection with it. It applies from the next connection.")
            }
            if !viewModel.deployment.services.isEmpty { httpsSection }
            if viewModel.deployment.services.contains(.xrayReality) { realitySection }
            if viewModel.deployment.services.contains(.openVPN) { openVPNSection }
            if !alwaysOn.isEmpty { lockedSection(alwaysOn, on: true, header: "Always on",
                                                 footer: "Their keys already keep a recording of the traffic unreadable, so these cannot be turned off.") }
            if !notYet.isEmpty { lockedSection(notYet, on: false, header: "Not available yet",
                                               footer: "These have no quantum-safe mode yet.") }
        }
        .screenTitle("Post-quantum encryption")
        #if os(iOS) || os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            state = await viewModel.loadPostQuantum()
            loaded = true
        }
    }

    private var httpsSection: some View {
        Section {
            Toggle("Quantum-safe HTTPS", isOn: switchBinding(\.https, channel: "https"))
                .disabled(working || state == nil)
        } header: {
            Text("Admin panels (HTTPS)")
        } footer: {
            if loaded && state == nil {
                Text("Update the agent on this server first: this version cannot switch these.")
            } else {
                Text("With this on, the web server offers the hybrid X25519MLKEM768 exchange first; browsers and apps without it keep the classical one. On by default.")
            }
        }
    }

    private var openVPNSection: some View {
        Section {
            Toggle("Quantum-safe OpenVPN", isOn: switchBinding(\.openvpn, channel: "openvpn"))
                .disabled(working || state?.openvpnInstalled != true)
        } header: {
            Text("OpenVPN")
        } footer: {
            if loaded && state == nil {
                Text("Update the agent on this server first: this version cannot switch these.")
            } else {
                Text("With this on, OpenVPN offers the hybrid X25519MLKEM768 exchange on its control channel; apps without it keep the classical one. On by default. OpenVPN restarts, and connected devices reconnect.")
            }
        }
    }

    private func switchBinding(_ field: KeyPath<Gryonixnexusd_V1_PostQuantumState, Bool>,
                               channel: String) -> Binding<Bool> {
        Binding(get: { state?[keyPath: field] ?? true }, set: { on in
            Task {
                working = true
                defer { working = false }
                if let updated = await viewModel.setPostQuantum(channel: channel, on: on) { state = updated }
            }
        })
    }

    private var alwaysOn: [Channel] {
        channels.filter { ["wireguard", "amneziawg", "shadowsocks"].contains($0.id) }
    }

    private var notYet: [Channel] { channels.filter { $0.id == "mesh" } }

    private func lockedSection(_ rows: [Channel], on: Bool, header: LocalizedStringKey,
                               footer: LocalizedStringKey) -> some View {
        Section {
            ForEach(rows) { channel in
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(channel.title, isOn: .constant(on)).disabled(true)
                    Text(channel.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text(header)
        } footer: {
            Text(footer)
        }
    }

    private var channels: [Channel] {
        Channel.channels(for: viewModel.deployment.services,
                         realityOn: viewModel.deployment.serviceSettings.xrayRealityPostQuantum)
    }

    private var realitySection: some View {
        Section {
            Toggle("Quantum-safe VLESS", isOn: Binding(
                get: { viewModel.deployment.serviceSettings.xrayRealityPostQuantum },
                set: { asking = $0 }))
            .disabled(working)
            .confirmationDialog(asking == true ? "Turn on quantum-safe VLESS?" : "Turn off quantum-safe VLESS?",
                                isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
                                titleVisibility: .visible) {
                Button(asking == true ? "Turn on" : "Turn off") {
                    if let on = asking { Task { await apply(on) } }
                    asking = nil
                }
                Button("Cancel", role: .cancel) { asking = nil }
            } message: {
                #if STORE_EDITION
                Text("The server restarts VLESS. Every VLESS device needs its configuration again. Apps without quantum-safe VLESS cannot connect while it is on.")
                #else
                Text("The server restarts VLESS. Every VLESS device needs its configuration again; this device gets it on its own. Apps without quantum-safe VLESS cannot connect while it is on.")
                #endif
            }
        } header: {
            Text("VLESS Reality")
        } footer: {
            Text("Adds a hybrid ML-KEM-768 and X25519 layer inside the VLESS stream, so a recording of the traffic cannot be opened later by a quantum computer. On by default when the agent on the server can apply it. Only apps that support quantum-safe VLESS can connect.")
        }
    }

    private func apply(_ on: Bool) async {
        working = true
        defer { working = false }
        guard await viewModel.setRealityPostQuantum(on) else { return }
        #if !STORE_EDITION
        await TunnelController.shared.refreshConfigurations(of: viewModel.deployment, protocolID: .xrayReality)
        #endif
        await viewModel.loadVPNClients(protocol: .xrayReality)
    }

    struct Channel: Identifiable, Equatable {
        let id: String
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
        let isProtected: Bool

        static func == (lhs: Channel, rhs: Channel) -> Bool {
            lhs.id == rhs.id && lhs.isProtected == rhs.isProtected
        }

        /// One row per channel that exists on the server
        static func channels(for services: Set<ServiceID>, realityOn: Bool = false) -> [Channel] {
            var rows: [Channel] = []
            if !services.isEmpty {
                rows.append(Channel(id: "https", title: "Admin panels (HTTPS)",
                                    detail: "The web server offers the hybrid X25519MLKEM768 exchange to browsers and apps that support it.",
                                    isProtected: true))
            }
            if services.contains(.wireguardVPN) {
                rows.append(Channel(id: "wireguard", title: "WireGuard",
                                    detail: "Every device has its own pre-shared key, which a quantum computer cannot work around.",
                                    isProtected: true))
            }
            if services.contains(.amneziaWG) {
                rows.append(Channel(id: "amneziawg", title: "AmneziaWG",
                                    detail: "Every device has its own pre-shared key, which a quantum computer cannot work around.",
                                    isProtected: true))
            }
            if services.contains(.shadowsocks) {
                rows.append(Channel(id: "shadowsocks", title: "Shadowsocks",
                                    detail: "Its 256-bit shared key is symmetric, so a recording stays unreadable.",
                                    isProtected: true))
            }
            if services.contains(.openVPN) {
                rows.append(Channel(id: "openvpn", title: "OpenVPN",
                                    detail: "The control channel is wrapped in a shared secret key that a recording alone does not reveal.",
                                    isProtected: true))
            }
            if services.contains(.xrayReality) {
                rows.append(Channel(id: "reality", title: "VLESS Reality",
                                    detail: realityOn
                                        ? "A hybrid ML-KEM-768 and X25519 layer runs inside the stream."
                                        : "Its key exchange uses X25519 only. Turn on quantum-safe VLESS above to add a hybrid layer.",
                                    isProtected: realityOn))
            }
            if services.contains(.headscale) || services.contains(.tailscaleNode) {
                rows.append(Channel(id: "mesh", title: "Mesh VPN (Headscale, Tailscale)",
                                    detail: "Tailscale has no quantum-safe key exchange yet.",
                                    isProtected: false))
            }
            return rows
        }
    }
}
