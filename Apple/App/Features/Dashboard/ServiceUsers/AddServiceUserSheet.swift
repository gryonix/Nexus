import AgentClient
import ServerControl
import SwiftUI

/// Creates a user, then shows the password once
struct AddServiceUserSheet: View {
    @ObservedObject var model: ServiceUsersModel
    let onClose: () -> Void
    @State private var login = ""
    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var role = ""
    @State private var revealed = false
    @State private var working = false
    @State private var created = false

    private var caps: ServiceUserCapabilities { model.capabilities }

    private var canSubmit: Bool {
        !login.isEmpty && (!caps.canSetPassword || password.count >= 8) && !working
    }

    var body: some View {
        PaneStack {
            Form {
                if created { createdSection } else { fields }
            }
            #if os(macOS)
            .groupedForm()
            .frame(minWidth: 460, minHeight: 420)
            #endif
            .screenTitle("New user")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { toolbar }
            .onAppear { if role.isEmpty { role = caps.roles.last ?? "" } }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            if !created { Button("Cancel", action: onClose) }
        }
        ToolbarItem(placement: .confirmationAction) {
            if created {
                Button("Done", action: onClose)
            } else {
                Button("Create", action: create).disabled(!canSubmit).keyboardShortcut(.defaultAction)
            }
        }
    }

    @ViewBuilder
    private var fields: some View {
        if let refusal = model.refusal {
            Section { Label(refusal, systemImage: HealthLevel.critical.systemImageName).font(.caption).foregroundStyle(StatusColor.critical) }
        }
        Section {
            TextField(caps.userIDIsEmail ? "E-mail" : "User name", text: $login)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #endif
            TextField("Display name", text: $displayName)
            if !caps.userIDIsEmail {
                TextField(caps.needsEmail ? "E-mail" : "E-mail (optional)", text: $email)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    #endif
            }
            if !caps.roles.isEmpty {
                WrappingPicker("Role", selection: $role) {
                    ForEach(caps.roles, id: \.self) { serviceUserRoleTitle($0).tag($0) }
                }
            }
        }
        if caps.canSetPassword { passwordSection }
    }

    private var passwordSection: some View {
        Section {
            passwordField
            PasswordGeneratorRows(password: $password, revealed: $revealed,
                                  saveable: password.count >= 8 && !login.isEmpty ? password : "") {
                await model.savePassword(login: login, password: password)
            }
        } header: {
            InfoSectionHeader("Password", note: "At least 8 characters. The app does not keep a copy, so write it down or copy it before applying.")
        }
    }

    private var passwordField: some View {
        HStack {
            if revealed {
                TextField("Password", text: $password)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
            } else {
                SecureField("Password", text: $password).textContentType(.newPassword)
            }
            Button { revealed.toggle() } label: {
                Label(revealed ? "Hide the password" : "Show the password",
                      systemImage: revealed ? "eye.slash" : "eye").labelStyle(.iconOnly)
            }
            .glassIconButtonStyle()
        }
    }

    @ViewBuilder
    private var createdSection: some View {
        if caps.canSetPassword { passwordCreated } else { invitationCreated }
    }

    private var invitationCreated: some View {
        Section {
            LabeledContent("E-mail") { Text(verbatim: login).textSelection(.enabled) }
        } header: {
            InfoSectionHeader("Invitation created", note: "The person can now sign up with this e-mail address.")
        }
    }

    private var passwordCreated: some View {
        Section {
            LabeledContent("User name") { Text(verbatim: login).textSelection(.enabled) }
            LabeledContent("Password") { Text(verbatim: password).textSelection(.enabled) }
            Button { SecretPasteboard.copy(password) } label: {
                Label("Copy password", systemImage: "doc.on.doc")
            }
            .rowActionButtonStyle()
            SavePasswordButton(password: password) {
                await model.savePassword(login: login, password: password)
            }
        } header: {
            InfoSectionHeader("User created", note: "This is the only time the password is shown. The app does not keep a copy.")
        }
    }

    private func create() {
        var request = Gryonixnexusd_V1_CreateServiceUserRequest()
        request.login = login.trimmingCharacters(in: .whitespaces)
        request.displayName = displayName
        request.email = caps.userIDIsEmail ? request.login : email
        request.password = caps.canSetPassword ? password : ""
        request.role = role
        working = true
        Task {
            created = await model.create(request)
            working = false
        }
    }
}
