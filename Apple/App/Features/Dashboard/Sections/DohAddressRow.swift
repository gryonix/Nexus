import ServerControl
import VPNProfile
import ServiceCatalog
import SwiftUI

/// The secret DNS-over-HTTPS address, with copy and profile
struct DohAddressRow: View {
    var viewModel: DashboardViewModel
    let service: ServiceID
    @State private var address: String?
    @State private var loaded = false
    @State private var note: String?
    #if !STORE_EDITION
    @State private var busy = false
    @State private var sharedProfile: URL?
    #endif
    @State private var deviceName = DohDeviceName.thisDevice

    /// AdGuard names each device in its query log
    private var namesDevices: Bool { service == .adguardHome }

    /// The address this device's profile and proxy use
    private func personal(_ address: String) -> String {
        namesDevices ? DoHClientID.url(address, device: deviceName) : address
    }

    var body: some View {
        if viewModel.wantsDoh(service) {
            VStack(alignment: .leading, spacing: 6) {
                content
                if let note {
                    Text(note).font(.caption).foregroundStyle(.secondary)
                }
            }
            .task(id: viewModel.deployment.serviceSettings) { await load() }
            #if !STORE_EDITION
            .onChange(of: deviceName) { sharedProfile = address.map(personal).flatMap(profileFile) }
            #endif
        }
    }

    @ViewBuilder
    private var content: some View {
        if let address {
            LabeledContent("DNS-over-HTTPS address") {
                Text(verbatim: address)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .lineLimit(2)
            }
            if namesDevices {
                TextField("Device name in the query log", text: $deviceName)
                    #if !os(tvOS)
                    .textFieldStyle(.roundedBorder)
                    #endif
            }
            HStack {
                Button("Copy address", systemImage: "doc.on.doc") { copy(personal(address)) }
                Spacer()
                #if !STORE_EDITION
                #if !os(tvOS)
                if let file = sharedProfile {
                    ShareLink(item: file) { Label("Share profile", systemImage: "square.and.arrow.up") }
                }
                #endif
                Button("Install DNS profile", systemImage: "gear.badge.checkmark") { install(personal(address)) }
                    .disabled(busy)
                #endif
            }
            .buttonStyle(.borderless)
            #if os(macOS)
            MacDNSProxyToggle(address: personal(address), serverName: viewModel.deployment.name)
            #endif
            DohMethodsExplained()
        } else if loaded {
            Text("The address appears once the server has applied DNS over HTTPS.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            ProgressView().controlSize(.small)
        }
    }

    private func load() async {
        address = try? await viewModel.dohAddress(of: service)
        #if !STORE_EDITION
        sharedProfile = address.map(personal).flatMap(profileFile)
        #endif
        loaded = true
    }

    private func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #elseif os(iOS)
        UIPasteboard.general.string = text
        #endif
        note = UIL10n.string("Copied. Keep this address private: it lets anyone use your DNS.")
    }

    #if !STORE_EDITION
    /// The profile written to a temporary file for sharing
    private func profileFile(_ url: String) -> URL? {
        guard let profile = DohProfile.mobileconfig(url: url, serverName: viewModel.deployment.name) else { return nil }
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(viewModel.deployment.name)-dns.mobileconfig")
        return (try? profile.write(to: file, options: .atomic)) == nil ? nil : file
    }

    private func install(_ url: String) {
        guard let profile = DohProfile.mobileconfig(url: url, serverName: viewModel.deployment.name) else { return }
        busy = true
        Task {
            do {
                let step = try await ProfileInstaller.install(profile, fileName: "\(viewModel.deployment.name)-dns.mobileconfig")
                note = step == .openSettings
                    ? UIL10n.string("Open Settings, tap Profile Downloaded and install it. Then turn it on under General › VPN & Device Management › DNS.")
                    : UIL10n.string("Confirm the install in the prompt. The profile then appears under System Settings › Network › Filters.")
            } catch {
                note = error.localizedDescription
            }
            busy = false
        }
    }
    #endif
}
