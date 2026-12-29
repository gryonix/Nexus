import Foundation
import SwiftUI

struct DashboardTabOrderView: View {
    /// The segments this particular server offers
    let available: [DashboardTab]
    let deploymentID: UUID

    @PaneDismiss private var dismiss

    var body: some View {
        PaneStack {
            ServerScreenSettingsForm(server: .init(available: available, deploymentID: deploymentID))
                .screenTitle("Server screen")
                #if os(iOS) || os(tvOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 360)
        #endif
    }
}

/// Sections, start section and list look of the server screen
struct ServerScreenSettingsForm: View {
    /// The server whose sections can be switched off
    struct Server {
        let available: [DashboardTab]
        let deploymentID: UUID
    }

    let server: Server?

    @ObservedObject private var settings = DashboardTabSettings.shared

    var body: some View {
        ReorderableList(phone: .form) {
            Section {
                ForEach(settings.order) { tab in
                    row(tab)
                }
                .onMove { settings.move(fromOffsets: $0, toOffset: $1) }
            } header: {
                if server == nil {
                    InfoSectionHeader("Sections", note: "The order is the same on every server. Sections are switched off per server, from that server's own menu.")
                } else {
                    InfoSectionHeader("Sections", note: "The switches apply to this server only. The order is the same on every server; a section that a server does not have is never shown on it.")
                }
            }

            Section {
                WrappingPicker("Opens on", selection: $settings.startTab) {
                    ForEach(settings.order) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                #if !os(tvOS)
                ServerSectionStripRows()
                #endif
            }

            ServerScreenListSection()
        }
        .groupedForm()
        #if os(iOS) || os(tvOS)
        .environment(\.editMode, .constant(.active))
        #endif
    }

    @ViewBuilder private func row(_ tab: DashboardTab) -> some View {
        if let server, server.available.contains(tab) {
            Toggle(isOn: Binding(
                get: { settings.isVisible(tab, on: server.deploymentID) },
                set: { settings.setVisible($0, for: tab, on: server.deploymentID, available: server.available) }
            )) {
                label(tab)
            }
            .disabled(!settings.canHide(tab, on: server.deploymentID, available: server.available))
        } else if server == nil {
            label(tab)
        } else {
            LabeledContent {
                Text("Not on this server")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } label: {
                label(tab)
            }
            .foregroundStyle(.secondary)
        }
    }

    private func label(_ tab: DashboardTab) -> some View {
        HStack(spacing: 12) {
            Group {
                if tab == .vpn {
                    BrandMark.vpn(size: 20)
                } else {
                    Image(systemName: tab.systemImage)
                }
            }
            .rowIconFrame(22)
            .foregroundStyle(.secondary)
            Text(tab.title)
        }
    }
}
