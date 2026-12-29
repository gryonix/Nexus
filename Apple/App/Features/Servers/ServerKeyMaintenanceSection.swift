import ServerControl
import SwiftUI

/// New app key and host-key reset for a saved server
struct ServerKeyMaintenanceSection: View {
    let deploymentID: UUID
    let showsNewKey: Bool
    let onKeyReplaced: (Result<String, Error>) -> Void
    let onCredentialsChanged: () -> Void

    @State private var confirmingNewKey = false
    @State private var confirmingPinReset = false

    var body: some View {
        Section {
            if showsNewKey {
                Button(role: .destructive) {
                    confirmingNewKey = true
                } label: {
                    Label("Create New Key", systemImage: "key.horizontal")
                }
                .rowActionButtonStyle()
                .dangerTint()
            }
            Button(role: .destructive) {
                confirmingPinReset = true
            } label: {
                Label("Reset Pinned Host Keys", systemImage: "exclamationmark.shield")
            }
            .rowActionButtonStyle()
            .dangerTint()
        } footer: {
            Text("The host key is remembered on the first connection. Reset it if the server was reinstalled — otherwise the connection will be rejected.")
        }
        .alert("Create a new SSH key?", isPresented: $confirmingNewKey) {
            Button("Create New", role: .destructive) { Task { await regenerateKey() } }
                .dangerTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The old key will be deleted. The dashboard will not be able to connect until the new public key is in authorized_keys on the servers.")
        }
        .alert("Reset the pinned host keys?", isPresented: $confirmingPinReset) {
            Button("Reset", role: .destructive) {
                HostKeyPinStore(deploymentID: deploymentID).resetAll()
                onCredentialsChanged()
            }
            .dangerTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The next connection will trust whatever keys the servers present again.")
        }
    }

    private func regenerateKey() async {
        let id = deploymentID
        let result = await Task.detached(priority: .userInitiated) { () -> Result<String, Error> in
            do {
                let store = KeychainSSHIdentityStore(deploymentID: id)
                try store.delete()
                return .success(try store.loadOrGenerate().publicKeyOpenSSH)
            } catch { return .failure(error) }
        }.value
        onKeyReplaced(result)
        if case .success = result { onCredentialsChanged() }
    }
}
