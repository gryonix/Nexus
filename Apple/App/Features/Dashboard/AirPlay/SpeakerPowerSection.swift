import ServiceCatalog
import SwiftUI

/// Switching the speaker on and off with its players
struct SpeakerPowerSection: View {
    @Binding var values: [String: String]
    /// Whether the output is a Pi HDMI card
    let hdmi: Bool

    private static let delays = ["30", "60", "120", "300", "600", "1800"]
    private static let standardDelay = "120"

    private func switchBinding(_ key: String, standard: Bool) -> Binding<Bool> {
        Binding(get: {
            switch values[key] {
            case "yes": true
            case "no": false
            default: standard
            }
        }, set: { values[key] = $0 ? "yes" : "no" })
    }

    private var onBinding: Binding<Bool> { switchBinding("power_on_connect", standard: hdmi && values["cec_volume"] == "yes") }
    private var offBinding: Binding<Bool> { switchBinding("power_off_disconnect", standard: false) }

    private var delay: Binding<String> {
        Binding(get: {
            let stored = values["power_off_delay"] ?? ""
            return Self.delays.contains(stored) ? stored : Self.standardDelay
        }, set: { values["power_off_delay"] = $0 == Self.standardDelay ? "" : $0 })
    }

    var body: some View {
        Section {
            Toggle("Switch the speaker on when a device connects", isOn: onBinding)
                .infoNote("Switch the speaker on when a device connects",
                          "When a phone starts playing, the speaker is switched on over HDMI-CEC. Speakers that wake up from sound by themselves do not need this.")
            Toggle("Switch the speaker off after the device disconnects", isOn: offBinding)
                .infoNote("Switch the speaker off after the device disconnects",
                          "Some time after the last device disconnects, the speaker is switched off. It stays on while the TV is on or has taken over the speaker.")
            if offBinding.wrappedValue {
                WheelRow(title: "After", info: "How long the speaker waits after the last device disconnects before it is switched off.",
                         choices: Self.delays, selection: delay, startsOpen: startsOpen, text: Self.delayText)
            }
        } header: {
            Text("Power")
        } footer: {
            if hdmi {
                Text("The speaker is switched over HDMI-CEC.")
            } else {
                Text("Switching on relies on the speaker waking up from sound by itself. Switching off uses HDMI-CEC when the speaker is on the HDMI cable.")
            }
        }
    }

    private var startsOpen: Bool {
        #if DEBUG
        DemoSpeakerScreen.asked == "power-wheel"
        #else
        false
        #endif
    }

    private static func delayText(_ choice: String) -> Text {
        switch choice {
        case "30": Text(verbatim: "30 s").monospacedDigit()
        default: Text("\(String(Int(choice).map { $0 / 60 } ?? 0)) min").monospacedDigit()
        }
    }
}
