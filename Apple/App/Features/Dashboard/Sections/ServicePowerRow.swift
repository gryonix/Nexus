import ServerControl
import ServiceCatalog
import SwiftUI

/// Switching the speaker on and off with a packaged player
struct ServicePowerRow: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let onUpdate: (Deployment) -> Void
    @State private var values: [String: String]

    init(viewModel: DashboardViewModel, service: any ManagedService, onUpdate: @escaping (Deployment) -> Void) {
        self.viewModel = viewModel
        self.service = service
        self.onUpdate = onUpdate
        _values = State(initialValue: Self.values(of: viewModel.deployment.serviceSettings.powerOptions))
    }

    var body: some View {
        SpeakerPowerSection(values: $values, hdmi: false)
            .onChange(of: values) { offerEdit() }
            #if DEBUG
            .task {
                guard DemoSpeakerScreen.asked?.hasPrefix("power") == true else { return }
                values["power_on_connect"] = "yes"
                values["power_off_disconnect"] = "yes"
                values["power_off_delay"] = "300"
            }
            #endif
    }

    private static func values(of options: String) -> [String: String] {
        Dictionary(ShairportSyncService.parsedOptions(options).map { ($0.key, $0.value) }, uniquingKeysWith: { $1 })
    }

    /// Tells the bar whether the switches wait
    private func offerEdit() {
        let field = $values
        let saved = viewModel.deployment.serviceSettings.powerOptions
        let edit = PendingRowEdits.Edit(
            id: "speaker-power-\(service.id.rawValue)", text: .speaker,
            apply: { [viewModel, service, onUpdate] in
                let text = ShairportSyncService.optionsText(field.wrappedValue)
                guard let updated = await viewModel.setPowerOptions(text, reinstalling: service) else { return false }
                onUpdate(updated)
                return true
            },
            revert: { field.wrappedValue = Self.values(of: saved) })
        viewModel.rowEdits.offer(edit, changed: ShairportSyncService.optionsText(values) != saved)
    }
}
