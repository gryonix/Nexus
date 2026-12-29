import SwiftUI
import VPNTunnel
import WidgetKit

struct DevicesWidget: Widget {
    static let kind = "gryonixNexus.Devices"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FleetSnapshotProvider()) { entry in
            DevicesWidgetView(entry: entry)
                .gryonixWidget()
        }
        .configurationDisplayName("Devices")
        .description("The VPN devices on your servers, as the app last read them.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

/// Reads what the app last wrote
struct FleetSnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> TunnelEntry {
        WidgetSnapshotReader.placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (TunnelEntry) -> Void) {
        completion(context.isPreview ? WidgetSnapshotReader.placeholder
                                     : WidgetSnapshotReader.entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TunnelEntry>) -> Void) {
        completion(Timeline(entries: [WidgetSnapshotReader.entry()], policy: .never))
    }
}
