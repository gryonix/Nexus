import SwiftUI

struct ServiceAdminTokenCard: View {
    @ObservedObject var model: ServiceUsersModel
    let name: String
    @State private var token = ""

    var body: some View {
        Section {
            SecureField("Admin token", text: $token)
                .textContentType(.password)
                .autocorrectionDisabled()
            Button {
                Task { if await model.saveToken(token) { token = "" } }
            } label: {
                HStack {
                    Text("Save token")
                    Spacer()
                    if model.savingToken { ProgressView().controlSize(.small) }
                }
            }
            .disabled(token.trimmingCharacters(in: .whitespaces).isEmpty || model.savingToken)
        } header: {
            Text("Admin token")
        } footer: {
            Text(LocalizedStringKey(model.refusalCode == "admin_login_failed"
                 ? "The service refused the saved token. Create a new one in its own settings and paste it here."
                 : "Create a token in the settings of this service and paste it here. It is kept in the secret store of this server."))
        }
    }
}
