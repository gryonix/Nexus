import AgentClient
import ServerControl
import ServiceCatalog
import SwiftUI

/// Settings of the hub's Spotify, AirPlay and music library players
struct AudioHubSourcesSections: View {
    let saved: AudioHubSources
    @Binding var draft: AudioHubSources
    var outputs: [Gryonixnexusd_V1_AudioOutput] = []
    var outputsError: String?

    var body: some View {
        if saved.hasSpotify {
            player("spotify", header: "Spotify", rows: AudioHubPlayerCatalog.spotify,
                   footer: "How this machine appears in Spotify and how it plays. Applying restarts the Spotify player; music pauses for a few seconds.",
                   extra: AnyView(AirPlayOutputPicker(outputs: outputs, error: outputsError, output: spotifyOutput, mixer: spotifyMixer)))
        }
        if saved.hasAirPlay {
            player("airplay", header: "AirPlay", rows: AudioHubPlayerCatalog.airPlay,
                   footer: "The name this machine shows in the AirPlay list. Applying restarts the AirPlay speaker.")
        }
        if saved.hasLibrary {
            player("mpd", header: "MPD", rows: AudioHubPlayerCatalog.library,
                   footer: "The music library on this machine, as MPD apps on your phone or computer see it. Applying restarts the library player.")
        }
    }

    private func player(_ prefix: String, header: String, rows: [SpeakerSetting], footer: LocalizedStringKey,
                        extra: AnyView? = nil) -> some View {
        Section {
            TechnicalField(title: "Speaker name", prompt: saved.values["\(prefix).name"] ?? "",
                           text: text("\(prefix).name"), spokenName: true)
            if let extra { extra }
            ForEach(rows) { SpeakerSettingRow(setting: $0, values: values(prefix)) }
        } header: {
            Text(verbatim: header)
        } footer: {
            Text(footer)
        }
    }

    private var spotifyOutput: Binding<String> {
        Binding(get: { ShairportSyncService.listedDevice(draft.values["spotify.device"] ?? "") },
                set: { setSpotifyOutput($0, mixer: draft.values["spotify.mixer"] ?? "") })
    }

    private var spotifyMixer: Binding<String> {
        Binding(get: { draft.values["spotify.mixer"] ?? "" },
                set: { setSpotifyOutput(spotifyOutput.wrappedValue, mixer: $0) })
    }

    /// Writes the output keys so they agree with each other
    private func setSpotifyOutput(_ output: String, mixer: String) {
        let keys = ShairportSyncService.hubSpotifyOutput(output, mixer: mixer,
                                                         volumeController: draft.values["spotify.volume_controller"] ?? "")
        for (key, value) in keys { draft.values["spotify.\(key)"] = value }
    }

    private func text(_ id: String) -> Binding<String> {
        Binding(get: { draft.values[id] ?? "" }, set: { draft.values[id] = $0 })
    }

    /// One player's values without its prefix
    private func values(_ prefix: String) -> Binding<[String: String]> {
        let lead = "\(prefix)."
        return Binding(
            get: {
                Dictionary(uniqueKeysWithValues: draft.values.compactMap { id, value in
                    id.hasPrefix(lead) ? (String(id.dropFirst(lead.count)), value) : nil
                })
            },
            set: { fresh in
                for (key, value) in fresh { draft.values[lead + key] = value }
            })
    }
}
