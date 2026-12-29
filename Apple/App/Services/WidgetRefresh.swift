#if !os(tvOS)
import WidgetKit
#endif

/// Asking the widgets to redraw, in one place
enum WidgetRefresh {
    static func reload() {
        #if !targetEnvironment(simulator) && !os(tvOS)
        WidgetCenter.shared.reloadAllTimelines()
        #if !STORE_EDITION
        if #available(iOS 18.0, macOS 26.0, *) {
            ControlCenter.shared.reloadControls(ofKind: WidgetKinds.vpnControl)
        }
        #endif
        #endif
    }
}
