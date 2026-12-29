import SwiftUI

/// Opens the hub's remote control
struct AudioHubRow: View {
    var viewModel: DashboardViewModel

    var body: some View {
        PaneLink {
            AudioHubView(viewModel: viewModel)
        } label: {
            Label("Audio hub controls", systemImage: "slider.horizontal.3")
        }
    }
}
