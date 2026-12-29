import SwiftUI

/// Saves the password in Login & Passwords and shows the outcome
struct SavePasswordButton: View {
    let password: String
    let save: () async -> Bool
    @State private var phase = Phase.idle

    private enum Phase { case idle, saving, saved, failed }

    var body: some View {
        Button {
            phase = .saving
            Task { phase = await save() ? .saved : .failed }
        } label: {
            label
        }
        .rowActionButtonStyle()
        .disabled(password.isEmpty || phase == .saving)
        .onChange(of: password) { _, _ in phase = .idle }
    }

    @ViewBuilder
    private var label: some View {
        switch phase {
        case .idle: Label("Save to Passwords", systemImage: "key.horizontal")
        case .saving: HStack { ProgressView(); Text("Save to Passwords") }
        case .saved: Label("Saved to Passwords", systemImage: "checkmark.circle")
        case .failed: Label("Could not save. Try again.", systemImage: "exclamationmark.triangle")
        }
    }
}
