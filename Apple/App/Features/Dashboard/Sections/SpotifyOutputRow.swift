import AgentClient
import ServerControl
import ServiceCatalog
import SwiftUI

/// Chooses the sound card Spotify Connect plays through
struct SpotifyOutputRow: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let onUpdate: (Deployment) -> Void
    @State private var output: String
    @State private var mixer: String
    @State private var outputs: [Gryonixnexusd_V1_AudioOutput] = []
    @State private var error: String?

    init(viewModel: DashboardViewModel, service: any ManagedService, onUpdate: @escaping (Deployment) -> Void) {
        self.viewModel = viewModel
        self.service = service
        self.onUpdate = onUpdate
        let settings = viewModel.deployment.serviceSettings
        _output = State(initialValue: settings.spotifyOutput.isEmpty ? "default" : settings.spotifyOutput)
        _mixer = State(initialValue: settings.spotifyMixer)
    }

    var body: some View {
        AirPlayOutputPicker(outputs: outputs, error: error, output: $output, mixer: $mixer)
            .onChange(of: output) { offerEdit() }
            .onChange(of: mixer) { offerEdit() }
            .task { await load() }
    }

    private func offerEdit() {
        let (field, control) = ($output, $mixer)
        let saved = viewModel.deployment.serviceSettings
        let savedOutput = saved.spotifyOutput.isEmpty ? "default" : saved.spotifyOutput
        let edit = PendingRowEdits.Edit(
            id: "spotify-output-\(service.id.rawValue)", text: .speaker,
            apply: { [viewModel, service, onUpdate] in
                guard let updated = await viewModel.setSpotifyOutput(field.wrappedValue, mixer: control.wrappedValue,
                                                                     reinstalling: service) else { return false }
                onUpdate(updated)
                return true
            },
            revert: { field.wrappedValue = savedOutput; control.wrappedValue = saved.spotifyMixer })
        viewModel.rowEdits.offer(edit, changed: output != savedOutput || mixer != saved.spotifyMixer)
    }

    private func load() async {
        do {
            outputs = try await viewModel.fetchAudioOutputs()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}
