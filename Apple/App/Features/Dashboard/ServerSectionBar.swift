#if os(iOS)
import SwiftUI
import UIKit

@available(iOS 26.0, *)
struct ServerSectionBar: View {
    let tabs: [DashboardTab]
    let labels: SectionLabels
    let tunnelActive: Bool
    @Binding var selection: DashboardTab
    let menu: (DashboardTab) -> UIMenu?
    @Environment(\.verticalSizeClass) private var height

    /// Apple's low bar: the text beside the icon, or alone
    private var isInline: Bool { labels == .text || labels == .beside || (labels == .below && height == .compact) }

    var body: some View {
        GlassTabBar(buttons: tabs.map(button), isInline: isInline, chosen: tabs.firstIndex(of: selection),
                    identifier: "dashboard.sections", probe: "sections",
                    select: { if tabs.indices.contains($0) { selection = tabs[$0] } },
                    menu: { tabs.indices.contains($0) ? menu(tabs[$0]) : nil })
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 8)
    }

    private func button(_ tab: DashboardTab) -> TabStrip.Button {
        TabStrip.Button(title: labels.showsTitle ? tab.localizedTitle : "",
                        iconName: labels.showsIcon ? tab.iconName(tunnelActive: tunnelActive) : "",
                        identifier: "dashboard.section.\(tab.rawValue)",
                        spoken: tab.localizedTitle)
    }
}
#endif
