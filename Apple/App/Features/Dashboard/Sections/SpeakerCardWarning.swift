import ServerControl
import SwiftUI

/// Warns when Spotify's chosen sound card is not plugged in
struct SpeakerCardWarning: View {
    var viewModel: DashboardViewModel
    let chooseOutput: () -> Void
    @State private var missingCard: String?

    var body: some View {
        Group {
            if let missingCard {
                VStack(alignment: .leading, spacing: 6) {
                    Label(UIL10n.string("The sound card %@ is not connected. Plug it in or choose another output.",
                                        missingCard),
                          systemImage: "hifispeaker.slash")
                        .foregroundStyle(StatusColor.warning)
                    Button("Choose output", action: chooseOutput)
                        .buttonStyle(.borderless)
                }
                .font(.callout)
            }
        }
        .task(id: viewModel.deployment.serviceSettings.spotifyOutput) { await check() }
    }

    private func check() async {
        let chosen = viewModel.deployment.serviceSettings.spotifyOutput
        guard viewModel.deployment.usesAgent, !chosen.isEmpty, chosen != "default",
              let outputs = try? await viewModel.fetchAudioOutputs() else {
            missingCard = nil
            return
        }
        missingCard = outputs.contains { $0.device == chosen } ? nil : Self.cardName(chosen)
    }

    /// The card part of an ALSA device name
    static func cardName(_ device: String) -> String {
        guard let range = device.range(of: "CARD=") else { return device }
        return String(device[range.upperBound...].prefix { $0 != "," })
    }
}
