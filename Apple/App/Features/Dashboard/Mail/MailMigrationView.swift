import AgentControl
import ServerControl
import ServiceCatalog
import SwiftUI

struct MailMigrationView: View {
    var viewModel: DashboardViewModel
    @State private var model: MailMigrationModel
    @State private var confirmFinish = false
    @State private var confirmRollBack = false
    @State private var confirmCancel = false
    @State private var confirmRemoveOld = false

    init(viewModel: DashboardViewModel, oldEngine: ServiceID) {
        self.viewModel = viewModel
        _model = State(initialValue: MailMigrationModel(
            oldEngine: oldEngine,
            operations: { try await viewModel.agentMailMigration() },
            context: { await viewModel.mailMigrationContext() },
            adopted: { viewModel.recordMigratedMail(to: $0) },
            rolledBack: { viewModel.recordRolledBackMail(from: $0) }))
    }

    var body: some View {
        dialogs(sheets(list))
    }

    private var list: some View {
        CardList {
            introduction
            if let busy = model.busyText {
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(verbatim: busy).font(.callout).lineLimit(3)
                    }
                    if let progress = model.progress, progress.total > 0 {
                        ProgressView(value: Double(progress.done), total: Double(progress.total)) {
                            Text(verbatim: progress.mailbox).font(.caption)
                        }
                    }
                }
            }
            if let message = model.errorMessage {
                Section {
                    Label { Text(verbatim: message) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .foregroundStyle(.red)
                        .font(.callout)
                }
            }
            switch model.status.stage {
            case .idle: idleActions
            case .started, .copied: runningSections
            case .finalized: finalizedSections
            }
        }
        .screenTitle("Migrate mail")
        .raisedNavigationTitle()
        .refreshableWithShortcut { await model.refresh() }
        .task { await model.refresh() }
    }

    private var introduction: some View {
        Section {
            switch model.status.stage {
            case .idle:
                Text("Move your mail to a new mail server. Both run side by side and nothing changes for your senders until you finish.")
            case .started, .copied:
                Text("Copy the mail, save the new passwords, then finish. Until you finish, the old server keeps serving your mail.")
            case .finalized:
                Text("The new server is serving your mail. The old one is stopped, not removed.")
            }
        }
        .font(.callout)
    }

    private var idleActions: some View {
        Section {
            Picker("Move mail to", selection: Binding(get: { model.chosenEngine }, set: { model.chosenEngine = $0 })) {
                ForEach(model.candidates, id: \.rawValue) { engine in
                    Text(verbatim: ServiceRegistry.service(engine)?.displayName ?? engine.rawValue).tag(engine)
                }
            }
            .disabled(model.isBusy)
            Button {
                Task { await model.start() }
            } label: {
                Label("Start migration", systemImage: "arrow.triangle.2.circlepath")
            }
            .disabled(model.isBusy || !model.isLoaded)
        }
    }

    @ViewBuilder
    private var runningSections: some View {
        Section("Mailboxes") {
            ForEach(model.status.mailboxes) { mailbox in
                MailMigrationMailboxRow(mailbox: mailbox)
            }
        }
        Section {
            Button {
                Task { await model.copy() }
            } label: {
                Label("Copy mail", systemImage: "tray.and.arrow.down")
            }
            .disabled(model.isBusy)
            Button {
                Task { await model.showPasswords() }
            } label: {
                Label("Show new passwords", systemImage: "key")
            }
            .disabled(model.isBusy)
            Button {
                Task { await model.showDNS() }
            } label: {
                Label("DKIM records", systemImage: "network")
            }
            .disabled(model.isBusy)
        }
        Section {
            Button {
                confirmFinish = true
            } label: {
                Label("Finish migration", systemImage: "checkmark.seal")
            }
            .disabled(model.isBusy || !model.status.canFinalize)
            Button(role: .destructive) {
                confirmCancel = true
            } label: {
                Label("Cancel migration", systemImage: "xmark.circle")
            }
            .dangerTint()
            .disabled(model.isBusy)
        } footer: {
            if !model.status.canFinalize {
                Text("Finish unlocks once every mailbox matches and you have seen the new passwords.")
            }
        }
    }

    @ViewBuilder
    private var finalizedSections: some View {
        Section("Mailboxes") {
            ForEach(model.status.mailboxes) { mailbox in
                MailMigrationMailboxRow(mailbox: mailbox)
            }
        }
        if model.targetEngine == AgentMailMigration.adminEngine {
            Section {
                PaneLink {
                    EngineAdminView(viewModel: viewModel, service: AgentMailMigration.adminEngine)
                } label: {
                    Label("Administrator login", systemImage: "key")
                }
            }
        }
        Section {
            Button {
                confirmRollBack = true
            } label: {
                Label("Roll back", systemImage: "arrow.uturn.backward")
            }
            .disabled(model.isBusy)
            Button(role: .destructive) {
                confirmRemoveOld = true
            } label: {
                Label("Remove the old server", systemImage: "trash")
            }
            .dangerTint()
            .disabled(model.isBusy)
        }
    }

    private func sheets(_ base: some View) -> some View {
        base.paneSheet(isPresented: Binding(get: { model.passwords != nil }, set: { if !$0 { model.passwords = nil } })) {
            MailMigrationPasswordsSheet(passwords: model.passwords ?? [], onDone: { model.passwords = nil })
        }
        .paneSheet(isPresented: Binding(get: { model.dkimRecords != nil }, set: { if !$0 { model.dkimRecords = nil } })) {
            NavigationStack {
                DKIMRecordView(records: model.dkimRecords ?? [], onDone: { model.dkimRecords = nil })
            }
        }
    }

    private func dialogs(_ base: some View) -> some View {
        base.confirmationDialog("Finish migration?", isPresented: $confirmFinish, titleVisibility: .visible) {
            Button("Finish migration") { Task { await model.finalize() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The new server takes over the mail ports and the web address, and the old one is stopped. The old one keeps its data, so you can still roll back.")
        }
        .confirmationDialog("Roll back to the old server?", isPresented: $confirmRollBack, titleVisibility: .visible) {
            Button("Roll back") { Task { await model.rollBack() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The old server starts serving mail again. Mail that already reached the new server stays there.")
        }
        .confirmationDialog("Cancel migration", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Cancel migration", role: .destructive) {
                Task {
                    await model.cancel()
                    if model.status.stage == .idle { await removeNew() }
                }
            }
            .dangerTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The new server and the mail copied to it are removed. The old server is not touched.")
        }
        .confirmationDialog("Remove the old server", isPresented: $confirmRemoveOld, titleVisibility: .visible) {
            Button("Remove the old server", role: .destructive) {
                Task { await removeOld() }
            }
            .dangerTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its mail and settings are deleted from this server. You can no longer roll back.")
        }
    }

    private func removeOld() async {
        guard let service = ServiceRegistry.service(model.sourceEngine) else { return }
        _ = await viewModel.uninstall(service, purge: PurgeOptions(data: true))
        await model.refresh()
    }

    private func removeNew() async {
        guard let service = ServiceRegistry.service(model.targetEngine) else { return }
        _ = await viewModel.uninstall(service, purge: PurgeOptions(data: true))
        await model.refresh()
    }
}

private struct MailMigrationMailboxRow: View {
    let mailbox: MailMigrationMailbox

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: mailbox.address).lineLimit(1).truncationMode(.middle)
                Text("\(Int(mailbox.copiedMessages)) of \(Int(mailbox.sourceMessages)) messages")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !mailbox.detail.isEmpty {
                    Text(verbatim: mailbox.detail).font(.caption).foregroundStyle(.orange)
                }
            }
            Spacer()
            Image(systemName: mailbox.verified ? "checkmark.circle.fill" : "circle.dotted")
                .foregroundStyle(mailbox.verified ? Color.green : Color.secondary)
        }
    }
}

private struct MailMigrationPasswordsSheet: View {
    let passwords: [MailMigrationPassword]
    let onDone: () -> Void

    var body: some View {
        PaneStack {
            Form {
                Section {
                    ForEach(passwords) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: entry.address).font(.callout)
                            Text(verbatim: entry.password).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        }
                    }
                } footer: {
                    Text("Every mailbox gets a new password on the new server. Save them: they are kept here only until you finish.")
                }
                Section {
                    Button {
                        SecretPasteboard.copy(passwords.map { "\($0.address): \($0.password)" }.joined(separator: "\n"))
                    } label: {
                        Label("Copy all", systemImage: "doc.on.doc")
                    }
                }
            }
            .groupedForm()
            .screenTitle("New passwords")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 460)
        #endif
    }
}
