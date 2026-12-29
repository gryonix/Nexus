import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Vibration and every sound the app makes, in one place
struct SoundsAndHapticsView: View {
    @State private var hapticsLevel = Haptics.level
    @State private var soundsChanged = false
    @AppStorage(OperationSound.key) private var operationSound = false

    var body: some View {
        Form {
            Section {
                WrappingPicker("Haptic feedback", selection: $hapticsLevel) {
                    ForEach(Haptics.Level.allCases) { level in
                        Text(level.title).tag(level)
                    }
                }
                .onChange(of: hapticsLevel) { _, level in Haptics.level = level }
            } header: {
                InfoSectionHeader("Haptic feedback", note: "All: buttons, switches, choices and swipes answer with a short tap. Important only: just finished operations, failures and buttons that delete something.")
            }
            NotifySoundsSection { soundsChanged = true }
            Section {
                Toggle("Sound when an operation finishes", isOn: $operationSound)
            } footer: {
                Text("While the app is open, a finished install, update or backup plays the sound chosen for long operations above.")
            }
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("Sounds and haptics")
        .raisedNavigationTitle()
        .onDisappear {
            guard soundsChanged else { return }
            soundsChanged = false
            NotifyFleetSync.shared.syncAll()
        }
    }
}

/// The in-app sound for a finished operation
@MainActor
enum OperationSound {
    static let key = "sounds.operationFinished"

    static func playIfWanted() {
        guard UserDefaults.standard.bool(forKey: key), appIsInFront else { return }
        NotifySounds.sound(.operations).play()
    }

    private static var appIsInFront: Bool {
        #if os(iOS)
        UIApplication.shared.applicationState == .active
        #elseif os(macOS)
        NSApp.isActive
        #else
        false
        #endif
    }
}

/// A sound for each kind of alert
struct NotifySoundsSection: View {
    let onChange: () -> Void

    var body: some View {
        Section {
            ForEach(NotifySoundGroup.allCases) { group in
                NotifySoundPicker(group: group, onChange: onChange)
            }
        } header: {
            InfoSectionHeader("Sounds", note: "Each kind of alert can play its own sound on this device. Default is the system's notification sound.")
        }
    }
}

struct NotifySoundPicker: View {
    let group: NotifySoundGroup
    let onChange: () -> Void
    @AppStorage private var raw: String

    init(group: NotifySoundGroup, onChange: @escaping () -> Void) {
        self.group = group
        self.onChange = onChange
        _raw = AppStorage(wrappedValue: NotifySound.standard.rawValue, NotifySounds.key(group))
    }

    var body: some View {
        WrappingPicker(group.title, selection: Binding(
            get: { NotifySound(rawValue: raw) ?? .standard },
            set: { picked in
                raw = picked.rawValue
                picked.play()
                onChange()
            })) {
            ForEach(NotifySound.allCases) { sound in
                Text(sound.title).tag(sound)
            }
        }
    }
}
