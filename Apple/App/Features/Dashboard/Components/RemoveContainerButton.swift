import AgentClient
import SwiftUI

/// Offers to remove the container that blocks an install
struct RemoveContainerButton: View {
    @ObservedObject var operation: LongOperationState
    let onDismiss: () -> Void
    @State private var asking = false
    @State private var removing = false

    private var container: String? {
        guard let text = operation.errorMessage,
              let refusal = AgentRefusals.shared.find(in: text),
              refusal.reason == "install.container_name_taken" else { return nil }
        return refusal.args.first
    }

    var body: some View {
        if let container, operation.removeContainerAndRetry != nil {
            Button(role: .destructive) { asking = true } label: {
                Label("Remove this container…", systemImage: "trash")
            }
            .dangerTint()
            .disabled(removing)
            .confirmationDialog("Remove the container “\(container)”?", isPresented: $asking, titleVisibility: .visible) {
                Button("Remove and install again", role: .destructive) { remove(container) }.dangerTint()
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The container is stopped and deleted. Its volumes and the files it used on the server stay.")
            }
        }
    }

    private func remove(_ name: String) {
        guard let action = operation.removeContainerAndRetry else { return }
        removing = true
        Task {
            let done = await action(name)
            removing = false
            if done { onDismiss() }
        }
    }
}
