import Foundation
#if os(iOS) || os(tvOS)
import UIKit
#endif

/// The sections the shell actually shows, in the user's order
@MainActor
enum ShellSections {
    static func visible(order: [AppTab],
                        metricsRaw: String,
                        vpnRaw: String,
                        containersRaw: String,
                        terminalRaw: String) -> [AppTab] {
        let metrics = MetricsDisplaySettings.placement(from: metricsRaw)
        #if !STORE_EDITION
        let vpn = VPNDisplaySettings.placement(from: vpnRaw)
        #endif
        let containers = ContainersDisplaySettings.placement(from: containersRaw)
        let terminal = TerminalDisplaySettings.placement(from: terminalRaw)
        return order.filter { tab in
            switch tab {
            case .metrics: return metrics.showsDashboardTab
            #if !STORE_EDITION
            case .vpn: return vpn.showsTab
            #endif
            case .containers: return containers.showsTab
            case .terminal: return terminal.showsTab
            default: return true
            }
        }
    }

    /// The same, read from the stored settings
    static func visibleNow(_ defaults: UserDefaults = .standard) -> [AppTab] {
        visible(
            order: TabBarSettings.shared.visibleTabs,
            metricsRaw: defaults.string(forKey: MetricsDisplaySettings.placementKey)
                ?? MetricsPlacement.both.rawValue,
            vpnRaw: defaults.string(forKey: VPNDisplaySettings.placementKey)
                ?? VPNPlacement.both.rawValue,
            containersRaw: defaults.string(forKey: ContainersDisplaySettings.placementKey)
                ?? ContainersPlacement.server.rawValue,
            terminalRaw: defaults.string(forKey: TerminalDisplaySettings.placementKey)
                ?? TerminalPlacement.server.rawValue)
    }

    /// Whether Apple's bar can set one button apart
    static var canSetAside: Bool {
        #if os(iOS)
        if #available(iOS 27.0, *) { return true }
        #endif
        return false
    }

    static func aside(in visible: [AppTab], chosen: AppTab?) -> AppTab? {
        guard canSetAside, visible.count > 1, let chosen, visible.contains(chosen) else { return nil }
        return chosen
    }

    /// Sections the bar holds before "More" is needed
    static var barCapacity: Int {
        #if os(iOS) || os(tvOS)
        #if os(iOS)
        if #available(iOS 26.0, *) { return .max }
        #endif
        return UIDevice.current.userInterfaceIdiom == .pad ? .max : 5
        #else
        return .max
        #endif
    }

    /// The sections drawn as tabs, and the rest behind More
    static func onBar(_ visible: [AppTab], aside: AppTab? = nil) -> [AppTab] {
        if let aside { return visible.filter { $0 != aside } + [aside] }
        guard visible.count > barCapacity else { return visible }
        return Array(visible.prefix(barCapacity - 1))
    }

    static func behindMore(_ visible: [AppTab]) -> [AppTab] {
        guard visible.count > barCapacity else { return [] }
        return Array(visible.dropFirst(barCapacity - 1))
    }
}
