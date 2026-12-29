#if os(iOS)
import SwiftUI
import VPNTunnel
import WidgetKit

/// Hands WidgetKit's push token to the relays
@available(iOS 26.0, *)
struct WidgetPushes: WidgetPushHandler {
    func pushTokenDidChange(_ pushInfo: WidgetPushInfo, widgets: [WidgetInfo]) {
        let token = pushInfo.token.map { String(format: "%02x", $0) }.joined()
        Task { await WidgetFeed().registerWidgetToken(token) }
    }
}

/// Carries the push handler; offers no size, so never listed
@available(iOS 26.0, *)
struct WidgetPushAnchor: Widget {
    static let kind = "gryonixNexus.PushAnchor"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: Provider()) { _ in EmptyView() }
            .supportedFamilies([])
            .pushHandler(WidgetPushes.self)
    }

    struct Entry: TimelineEntry {
        let date: Date
    }

    struct Provider: TimelineProvider {
        func placeholder(in context: Context) -> Entry { Entry(date: Date()) }

        func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
            completion(Entry(date: Date()))
        }

        func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
            completion(Timeline(entries: [Entry(date: Date())], policy: .never))
        }
    }
}
#endif
