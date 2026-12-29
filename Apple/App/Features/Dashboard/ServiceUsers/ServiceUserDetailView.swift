import ServerControl
import SwiftUI

/// One user: edits wait in the bar until applied
struct ServiceUserDetailView: View {
    @ObservedObject var model: ServiceUsersModel
    let userID: String
    @State private var edit: ServiceUserEdit
    @State private var revealed = false
    @State private var applying = false
    @State private var applied = false
    @State private var confirmingDelete = false
    @PaneDismiss private var dismiss

    init(model: ServiceUsersModel, userID: String) {
        self.model = model
        self.userID = userID
        let user = model.user(userID) ?? ServiceUser()
        _edit = State(initialValue: ServiceUserEdit(role: user.role, enabled: user.enabled, quotaBytes: user.quotaBytes))
    }

    private var user: ServiceUser { model.user(userID) ?? ServiceUser() }
    private var caps: ServiceUserCapabilities { model.capabilities }

    private var changed: Bool {
        !edit.password.isEmpty || edit.role != user.role
            || edit.enabled != user.enabled || edit.quotaBytes != user.quotaBytes
    }

    private var phase: PendingChangesPhase? {
        if applying { return .applying }
        if applied { return .done }
        return changed ? .waiting : nil
    }

    var body: some View {
        Form {
            if let refusal = model.refusal {
                Section { Label(refusal, systemImage: HealthLevel.critical.systemImageName).font(.caption).foregroundStyle(StatusColor.critical) }
            }
            identitySection
            if caps.canSetPassword { passwordSection }
            accessSection
            if caps.canSetQuota { quotaSection }
            if caps.canDelete && !user.isSelf { deleteSection }
        }
        .screenTitle(user.shownName)
        .pendingChanges(phase, text: Self.pendingText, apply: apply, revert: revert)
        .confirmationDialog("Delete this user?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { delete() }.dangerTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(user.shownName) and their data are deleted from the service. This cannot be undone.")
        }
    }

    private static let pendingText = PendingChangesText(
        apply: "Apply changes", note: nil, applying: "Applying…", systemImage: "checkmark.circle")

    private var identitySection: some View {
        Section {
            LabeledContent("User name") { Text(verbatim: user.login).textSelection(.enabled) }
            if !user.email.isEmpty && user.email != user.login {
                LabeledContent("E-mail") { Text(verbatim: user.email).textSelection(.enabled) }
            }
            if user.isSelf {
                Text("The app signs in with this account, so it cannot be removed, switched off or made a regular user.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var passwordSection: some View {
        Section {
            HStack {
                if revealed {
                    TextField("New password", text: $edit.password)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                } else {
                    SecureField("New password", text: $edit.password).textContentType(.newPassword)
                }
                Button { revealed.toggle() } label: {
                    Label(revealed ? "Hide the password" : "Show the password",
                          systemImage: revealed ? "eye.slash" : "eye").labelStyle(.iconOnly)
                }
                .glassIconButtonStyle()
            }
            PasswordGeneratorRows(password: $edit.password, revealed: $revealed,
                                  saveable: edit.password.count >= 8 ? edit.password : "") {
                await model.savePassword(login: user.login, password: edit.password)
            }
            if !edit.password.isEmpty {
                Button { SecretPasteboard.copy(edit.password) } label: {
                    Label("Copy password", systemImage: "doc.on.doc")
                }
                .rowActionButtonStyle()
            }
        } header: {
            InfoSectionHeader("Password", note: "At least 8 characters. The app does not keep a copy, so write it down or copy it before applying.")
        }
    }

    @ViewBuilder
    private var accessSection: some View {
        if !caps.roles.isEmpty || caps.canSetEnabled {
            Section {
                if !caps.roles.isEmpty {
                    WrappingPicker("Role", selection: $edit.role) {
                        ForEach(caps.roles, id: \.self) { serviceUserRoleTitle($0).tag($0) }
                    }
                    .disabled(user.isSelf)
                }
                if caps.canSetEnabled {
                    Toggle("Account is on", isOn: $edit.enabled).disabled(user.isSelf)
                }
            }
        }
    }

    private var quotaSection: some View {
        Section {
            WheelRow(title: "Storage limit", info: "How much space this user may use. No limit leaves the service's own default.",
                     choices: ServiceUserQuota.choices(including: edit.quotaBytes),
                     selection: $edit.quotaBytes, startsOpen: ServiceUserQuota.startsOpen,
                     text: ServiceUserQuota.text)
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) { confirmingDelete = true } label: {
                Label("Delete user", systemImage: "trash")
            }
            .dangerTint()
        }
    }

    private func apply() {
        applying = true
        Task {
            await model.apply(edit, to: user)
            applying = false
            revert()
            applied = model.refusal == nil && model.failure == nil
            try? await Task.sleep(for: .seconds(1.5))
            applied = false
        }
    }

    private func revert() {
        edit = ServiceUserEdit(role: user.role, enabled: user.enabled, quotaBytes: user.quotaBytes)
    }

    private func delete() {
        Task { if await model.delete(user) { dismiss() } }
    }
}

/// The storage limits offered on the wheel
enum ServiceUserQuota {
    private static let gigabyte: Int64 = 1 << 30
    private static let steps: [Int64] = [0, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1024].map { $0 * gigabyte }

    static func choices(including current: Int64) -> [Int64] {
        (steps + [current]).reduce(into: [Int64]()) { if !$0.contains($1) { $0.append($1) } }.sorted()
    }

    static func text(_ bytes: Int64) -> Text {
        bytes == 0 ? Text("No limit") : Text(verbatim: serviceUserSizeText(bytes)).monospacedDigit()
    }

    static var startsOpen: Bool {
        #if DEBUG
        DemoUsersScreen.asked?.hasSuffix(":wheel") == true
        #else
        false
        #endif
    }
}
