import SwiftUI
import VPNTunnel
import WidgetKit

/// Shortcuts into the app, with the fleet's one-line state
struct QuickActionsWidgetView: View {
    let entry: FleetEntry
    /// The size to draw, when not inside WidgetKit
    var familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var environmentFamily

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    private struct Action: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let symbol: String
        let url: URL
    }

    private var actions: [Action] {
        [Action(id: "servers", title: "Servers", symbol: "server.rack",
                url: AppLink.url(for: .section("servers"))),
         Action(id: "metrics", title: "Metrics", symbol: "chart.xyaxis.line",
                url: AppLink.url(for: .section("metrics"))),
         Self.third,
         Action(id: "configurator", title: "Configurator", symbol: "wand.and.stars",
                url: AppLink.url(for: .section("configurator")))]
    }

    private static var third: Action {
        #if STORE_EDITION
        Action(id: "containers", title: "Containers", symbol: "shippingbox",
               url: AppLink.url(for: .section("containers")))
        #else
        Action(id: "vpn", title: "VPN", symbol: "network.badge.shield.half.filled",
               url: AppLink.url(for: .tunnel))
        #endif
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if family != .systemSmall { status }
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                if family == .systemSmall {
                    GridRow { tile(actions[0]); tile(actions[1]) }
                    GridRow { tile(actions[2]); tile(actions[3]) }
                } else {
                    GridRow { ForEach(actions) { tile($0) } }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var status: some View {
        let snapshot = entry.snapshot
        let verdict = snapshot.map(FleetPresentation.fleetVerdict) ?? .unknown
        return HStack(spacing: 6) {
            Image(systemName: FleetPresentation.symbol(verdict))
                .foregroundStyle(FleetPresentation.tint(verdict))
            Text(verbatim: line(snapshot)).font(.caption.weight(.semibold)).lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private func line(_ snapshot: FleetSnapshot?) -> String {
        guard let snapshot, !snapshot.servers.isEmpty else { return "gryonixNexus" }
        guard snapshot.servicesNeedingAttention > 0 else {
            return String(localized: "\(snapshot.servers.count) servers") + " · " + String(localized: "All well")
        }
        return String(localized: "\(snapshot.servicesNeedingAttention) need attention")
    }

    private func tile(_ action: Action) -> some View {
        Link(destination: action.url) {
            VStack(spacing: 4) {
                Image(systemName: action.symbol)
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .widgetAccentable()
                Text(action.title).font(.caption2.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 14).fill(.background.opacity(0.5)))
        }
    }
}
