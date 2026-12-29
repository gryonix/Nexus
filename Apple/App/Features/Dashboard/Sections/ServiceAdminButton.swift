import ServiceCatalog
import SwiftUI

struct ServiceAdminButton: View {
    let service: any ManagedService
    let webURL: URL?
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let url = ServiceAdmin.url(site: webURL, path: service.adminPath) {
            Button {
                openURL(url)
            } label: {
                Label("Service admin", systemImage: "slider.horizontal.3")
            }
        }
    }
}
