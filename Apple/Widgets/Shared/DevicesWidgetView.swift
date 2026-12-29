import SwiftUI
import VPNTunnel
import WidgetKit

struct DevicesWidgetView: View {
    let entry: TunnelEntry
    /// See `VPNStatusWidgetView.familyOverride`
    var familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var environmentFamily

    private var family: WidgetFamily { familyOverride ?? environmentFamily }
    private var snapshot: FleetSnapshot { entry.value }
    private var isLarge: Bool { family == .systemLarge }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            if snapshot.servers.isEmpty {
                Text(entry.available ? "No servers yet" : "Open gryonixNexus")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(snapshot.servers.prefix(isLarge ? 5 : 3)) { server in
                    row(server)
                }
            }
            Spacer(minLength: 0)
            Text(entry.available
                 ? UIL10n.string("Read %@", ReadingAge.text(of: snapshot.generatedAt))
                 : UIL10n.string("No reading yet"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(AppLink.url(for: .app))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "iphone.gen3")
                .foregroundStyle(.tint)
            Text(verbatim: "\(snapshot.deviceCount)")
                .font(.headline.monospacedDigit())
            Text("devices")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            #if !STORE_EDITION
            if snapshot.tunnel.status.isActive {
                TunnelPresentation.mark(snapshot.tunnel.status, size: 16)
                    .foregroundStyle(TunnelPresentation.tint(snapshot.tunnel.status,
                                                             isSimulated: snapshot.tunnel.isSimulated))
            }
            #endif
        }
    }

    private func row(_ server: FleetSnapshot.Server) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(verbatim: server.name)
                    .font(.callout)
                    .lineLimit(1)
                Spacer()
                if server.failure != nil {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(verbatim: "\(server.deviceCount)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if isLarge, !server.protocolSummary.isEmpty {
                Text(verbatim: server.protocolSummary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
