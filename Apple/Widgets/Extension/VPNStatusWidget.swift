import SwiftUI
import VPNTunnel
import WidgetKit

struct VPNStatusWidget: Widget {
    static let kind = "gryonixNexus.Status"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FleetSnapshotProvider()) { entry in
            VPNStatusWidgetView(entry: entry)
                .gryonixWidget()
        }
        .configurationDisplayName("VPN")
        .description("Whether this device's tunnel is up, and for how long.")
        .supportedFamilies(Self.families)
    }

    private static var families: [WidgetFamily] {
        #if os(iOS)
        [.systemSmall, .accessoryCircular, .accessoryInline, .accessoryRectangular]
        #else
        [.systemSmall]
        #endif
    }
}
