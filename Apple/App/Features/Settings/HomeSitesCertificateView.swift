import ServerControl
import SwiftUI
import UniformTypeIdentifiers

/// The one certificate behind the home sites of every server
struct HomeSitesCertificateView: View {
    @State private var checking = true
    @State private var shared: Shared?
    @State private var own: [Shared] = []
    @State private var notes: [Deployment.ID: String] = [:]
    #if !STORE_EDITION
    @State private var busy = false
    #endif

    struct Shared: Identifiable {
        let id: Deployment.ID
        let name: String
        let pem: String
    }

    var body: some View {
        CardList {
            Section {
                LabeledContent("This device") { Text(status).foregroundStyle(.secondary) }
                if let shared {
                    #if STORE_EDITION
                    #if !os(tvOS)
                    ShareLink(item: file(shared, label: SharedCertificate.rootName),
                              preview: SharePreview(SharedCertificate.rootName)) {
                        Label("Share file…", systemImage: "square.and.arrow.up")
                    }
                    #endif
                    #else
                    Button("Trust on this device") { trust(shared, label: SharedCertificate.rootName) }
                        .disabled(busy)
                    #endif
                    if let note = notes[shared.id] {
                        Text(note).font(.caption).foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text("One certificate covers the home sites of all your servers, so browsers and apps open them without a warning. Each server gets it on its own.")
            }
            if !own.isEmpty { ownSection }
        }
        .screenTitle("Home sites certificate")
        #if os(iOS) || os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await check() }
    }

    private var ownSection: some View {
        Section {
            ForEach(own) { server in
                VStack(alignment: .leading, spacing: 6) {
                    #if STORE_EDITION
                    #if os(tvOS)
                    Text(server.name)
                    #else
                    ShareLink(server.name, item: file(server, label: server.name), preview: SharePreview(server.name))
                    #endif
                    #else
                    Button(server.name) { trust(server, label: server.name) }.disabled(busy)
                    #endif
                    if let note = notes[server.id] {
                        Text(note).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Servers with their own certificate")
        } footer: {
            #if !STORE_EDITION
            Text("The agent on these servers is older and keeps its own certificate: trust each one here, or update the agent.")
            #endif
        }
    }

    private var status: LocalizedStringKey {
        if checking { return "Checking your servers…" }
        guard let shared else { return own.isEmpty ? "No server with an agent yet" : "Not shared yet" }
        return HomeSitesFleet.isTrusted(shared.pem) ? "Trusted" : "Not trusted yet"
    }

    /// Moves every server onto the shared root, sorting the rest
    private func check() async {
        checking = true
        defer { checking = false }
        let fleet = ((try? FileDeploymentStore().load()) ?? []).filter(\.usesAgent)
        var found: Shared?
        var others: [Shared] = []
        for deployment in fleet {
            guard let pem = try? await DashboardViewModel(deployment: deployment).homeSitesRootCA() else { continue }
            let row = Shared(id: deployment.id, name: deployment.name, pem: pem)
            if pem == HomeSitesAuthority.existingRoot()?.certificatePEM {
                if found == nil { found = row }
            } else {
                others.append(row)
            }
        }
        shared = found
        own = others
    }

    #if STORE_EDITION
    /// The certificate as a file, to be saved or sent
    private func file(_ server: Shared, label: String) -> CertificateFile {
        CertificateFile(name: "\(label)-root-ca.crt", pem: server.pem)
    }

    struct CertificateFile: Transferable {
        let name: String
        let pem: String

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .x509Certificate) { Data($0.pem.utf8) }
                .suggestedFileName(\.name)
        }
    }
    #else
    private func trust(_ server: Shared, label: String) {
        busy = true
        Task {
            do {
                notes[server.id] = try await HomeSitesFleet.offer(server.pem, label: label)
            } catch {
                notes[server.id] = error.localizedDescription
            }
            busy = false
        }
    }
    #endif
}
