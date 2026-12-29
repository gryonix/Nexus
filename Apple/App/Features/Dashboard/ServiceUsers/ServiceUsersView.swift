import ServerControl
import SwiftUI

/// Every user of one service
struct ServiceUsersView: View {
    @StateObject private var model: ServiceUsersModel
    let name: String
    @State private var showAdd = false
    @State private var openUser: String?

    init(viewModel: DashboardViewModel, serviceID: String, name: String) {
        _model = StateObject(wrappedValue: ServiceUsersModel(viewModel: viewModel, serviceID: serviceID))
        self.name = name
    }

    var body: some View {
        CardList {
            if let refusal = model.refusal, !model.asksForToken { problem(refusal) }
            if model.asksForToken { ServiceAdminTokenCard(model: model, name: name) }
            Section {
                content
            } header: {
                InfoSectionHeader("Users", note: "The accounts of this service. Changes are made on the server and shown here as the service reports them.")
            }
            if model.capabilities.canCreate {
                Section {
                    Button { showAdd = true } label: { Label("Add user", systemImage: "person.badge.plus") }
                }
            }
        }
        .screenTitle(name)
        .raisedNavigationTitle()
        .refreshableWithShortcut { await model.load() }
        .task {
            await model.load()
            #if DEBUG
            await openDemoScreen()
            #endif
        }
        .paneDestination(item: $openUser) { ServiceUserDetailView(model: model, userID: $0) }
        .toolbar {
            if model.capabilities.canCreate {
                ToolbarItem(placement: .primaryAction) {
                    Button { showAdd = true } label: { Label("Add user", systemImage: "plus") }
                }
            }
        }
        .paneSheet(isPresented: $showAdd) {
            AddServiceUserSheet(model: model) { showAdd = false }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let failure = model.failure {
            Label(failure, systemImage: HealthLevel.critical.systemImageName)
                .font(.caption)
                .foregroundStyle(StatusColor.critical)
        } else if !model.loaded {
            HStack { Text("Loading…"); Spacer(); ProgressView().controlSize(.small) }
        } else if model.users.isEmpty {
            Text("No users yet").font(.callout).foregroundStyle(.secondary)
        } else {
            ForEach(model.users, id: \.id) { user in
                PaneLink {
                    ServiceUserDetailView(model: model, userID: user.id)
                } label: {
                    ServiceUserRow(user: user)
                }
            }
        }
    }

    private func problem(_ text: String) -> some View {
        Section {
            Label(text, systemImage: HealthLevel.critical.systemImageName)
                .font(.caption)
                .foregroundStyle(StatusColor.critical)
        }
    }

    #if DEBUG
    private func openDemoScreen() async {
        guard DemoUsersScreen.serviceID == model.serviceID else { return }
        switch DemoUsersScreen.mode {
        case "add", "add-generator": showAdd = true
        case "user", "wheel": openUser = model.users.first { !$0.isSelf }?.id
        default: break
        }
    }
    #endif
}
