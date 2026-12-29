import ServiceCatalog
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct CompanionAppButton: View {
    let service: any ManagedService
    let webURL: URL?
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let target {
            Button {
                openURL(url(of: target))
            } label: {
                label(for: target)
            }
        }
    }

    private var app: CompanionApp? { service.companionApps.first }

    private var target: CompanionTarget? {
        #if os(iOS)
        CompanionLauncher.iosTarget(
            app: app,
            canOpen: { UIApplication.shared.canOpenURL($0) },
            web: webURL)
        #else
        CompanionLauncher.macTarget(app: app, web: webURL)
        #endif
    }

    private func url(of target: CompanionTarget) -> URL {
        switch target {
        case .app(let url), .store(let url), .web(let url): return url
        }
    }

    @ViewBuilder
    private func label(for target: CompanionTarget) -> some View {
        let name = app?.name ?? service.displayName
        switch target {
        case .app:
            Label("Open \(name)", systemImage: "arrow.up.forward.app")
        case .store:
            Label("Install \(name)", systemImage: "arrow.down.app")
        case .web:
            Label("Open website", systemImage: "safari")
        }
    }
}
