import SwiftUI
import WidgetKit

/// Everything this app puts outside its own window
@main
struct gryonixNexusWidgetBundle: WidgetBundle {
    var body: some Widget {
        #if !STORE_EDITION
        VPNStatusWidget()
        #endif
        DevicesWidget()
        ServerMetricsWidget()
        FleetHealthWidget()
        QuickActionsWidget()
        SecurityWidget()
        BackupsWidget()
        UpdatesWidget()
        controls
        #if os(iOS)
        pushes
        #if !STORE_EDITION
        VPNLiveActivity()
        #endif
        OperationLiveActivity()
        #endif
    }

    #if os(iOS)
    @WidgetBundleBuilder
    private var pushes: some Widget {
        if #available(iOS 26.0, *) {
            WidgetPushAnchor()
        }
    }
    #endif

    @WidgetBundleBuilder
    private var controls: some Widget {
        if #available(iOS 18.0, macOS 26.0, *) {
            #if !STORE_EDITION
            VPNControlWidget()
            #endif
            ServerStatusControl()
        }
    }
}
