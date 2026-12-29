import AgentControl
import ServiceCatalog
import SwiftUI

/// A mail engine's web admin address and login
struct EngineAdminView: View {
    var viewModel: DashboardViewModel
    let service: ServiceID
    @State private var login: MailEngineAdminLogin?
    @State private var showsPassword = false
    @State private var errorMessage: String?
    @Environment(\.openURL) private var openURL

    private var adminURL: URL? {
        ServiceAdmin.url(site: viewModel.webSites.first { $0.id == service.rawValue }?.url, path: "/admin")
    }

    var body: some View {
        CardList {
            Section {
                if let adminURL {
                    LabeledContent("Address") {
                        Text(verbatim: adminURL.absoluteString).textSelection(.enabled)
                    }
                    Button {
                        openURL(adminURL)
                    } label: {
                        Label("Open", systemImage: "safari")
                    }
                }
                if let login {
                    LabeledContent("Username") {
                        Text(verbatim: login.username).textSelection(.enabled)
                    }
                    LabeledContent("Password") {
                        Text(verbatim: showsPassword ? login.password : String(repeating: "•", count: 12))
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    Button {
                        showsPassword.toggle()
                    } label: {
                        Label(showsPassword ? "Hide" : "Show password", systemImage: showsPassword ? "eye.slash" : "eye")
                    }
                    Button {
                        SecretPasteboard.copy(login.password)
                    } label: {
                        Label("Copy password", systemImage: "doc.on.doc")
                    }
                }
            } footer: {
                Text("The login of the server's own admin page. It is not a mailbox password.")
            }
            if let errorMessage {
                Section {
                    Label { Text(verbatim: errorMessage) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .foregroundStyle(.red)
                        .font(.callout)
                }
            }
        }
        .screenTitle("Administrator login")
        .raisedNavigationTitle()
        .task { await load() }
    }

    private func load() async {
        do {
            login = try await viewModel.agentMailMigration().engineAdmin(of: service)
            errorMessage = nil
        } catch {
            errorMessage = MailMigrationModel.message(for: error)
        }
    }
}
