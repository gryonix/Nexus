import SwiftUI

/// The AirPlay speaker's version and name before it is installed
struct AirPlaySpeakerFields: View {
    @Binding var mode: String
    @Binding var name: String

    var body: some View {
        WrappingPicker("AirPlay version", selection: $mode) {
            Text(verbatim: "AirPlay 2").tag("airplay2")
            Text(verbatim: "AirPlay 1").tag("airplay1")
        }
        TechnicalField(title: "Speaker name", prompt: "gryonix", text: $name, spokenName: true)
    }
}
