import AgentControl
import ServerControl
import ServiceCatalog
import SwiftUI

struct ServicesSection: View {
    var viewModel: DashboardViewModel
    /// Prompts the user for the service's encrypted backup passphrase
    let requestPassphrase: (ServiceID) -> Void
    /// Opens the size estimate + options sheet for a wrapper-driven backup
    let requestBackup: (ServiceID) -> Void
    /// Opens the restore picker for this service
    let requestRestore: (ServiceID) -> Void
    /// Asks the parent to present the restart/update confirmation
    let requestConfirm: (PendingAction) -> Void
    /// Opens the removal confirmation for this service
    let requestUninstall: (ServiceID) -> Void
    let requestLogs: (ServiceID) -> Void
    let requestVPNDevices: (ServiceID) -> Void
    let onUpdate: (Deployment) -> Void
    /// The last row: opens the add-service flow
    var addService: (() -> Void)?
    @ObservedObject private var tabs = TabBarSettings.shared

    struct PendingAction: Identifiable {
        enum Kind { case restart, stop, update }
        let kind: Kind
        let serviceID: ServiceID
        let displayName: String
        var id: String { "\(kind)-\(serviceID.rawValue)" }

        var title: LocalizedStringKey {
            switch kind {
            case .restart: return "Restart \(displayName)?"
            case .stop: return "Stop \(displayName)?"
            case .update: return "Update \(displayName)?"
            }
        }

        var message: LocalizedStringKey {
            switch kind {
            case .restart: return "The service will be unavailable while it restarts."
            case .stop: return "The service stays offline until you start it again."
            case .update: return "A backup is taken first, and the service is rolled back if it does not come up. This may take up to 10 minutes — keep the app open."
            }
        }
    }

    var body: some View {
        Group { rows }
            .task(id: viewModel.deployment.id) {
                if let reopened = await viewModel.reopenServicesThatMustBePublic() { onUpdate(reopened) }
            }
    }

    @ViewBuilder
    private var rows: some View {
        if tabs.groupsServices(in: viewModel.services.map(\.id)) {
            Section {
            ForEach(groupedServices, id: \.category) { group in
                ServiceCategoryRow(viewModel: viewModel,
                                   category: group.category,
                                   services: group.services,
                                   requestPassphrase: requestPassphrase,
                                   requestBackup: requestBackup,
                                   requestRestore: requestRestore,
                                   requestConfirm: requestConfirm,
                                   requestUninstall: requestUninstall,
                                   requestLogs: requestLogs,
                                   requestVPNDevices: requestVPNDevices,
                                   onUpdate: onUpdate)
            }
            addServiceRow
            }
        } else {
            ForEach(viewModel.services, id: \.id) { service in
                ServiceRow(viewModel: viewModel,
                           service: service,
                           requestPassphrase: requestPassphrase,
                           requestBackup: requestBackup,
                           requestRestore: requestRestore,
                           requestConfirm: requestConfirm,
                           requestUninstall: requestUninstall,
                           requestLogs: requestLogs,
                           requestVPNDevices: requestVPNDevices,
                           onUpdate: onUpdate)
            }
            if addService != nil { Section { addServiceRow } }
        }
    }

    @ViewBuilder private var addServiceRow: some View {
        if let addService {
            Button(action: addService) {
                Label("Add service", systemImage: "plus.circle")
            }
            .infoNote("Add service", "Installs another service from the catalog onto this server.")
        }
    }

    private var groupedServices: [(category: ServiceCategory, services: [any ManagedService])] {
        var order: [ServiceCategory] = []
        var buckets: [ServiceCategory: [any ManagedService]] = [:]
        for service in viewModel.services {
            let category = service.displayCategory
            if buckets[category] == nil {
                buckets[category] = []
                order.append(category)
            }
            buckets[category, default: []].append(service)
        }
        return order.sorted().map { ($0, buckets[$0] ?? []) }
    }
}

private struct ServiceCategoryRow: View {
    var viewModel: DashboardViewModel
    let category: ServiceCategory
    let services: [any ManagedService]
    let requestPassphrase: (ServiceID) -> Void
    let requestBackup: (ServiceID) -> Void
    let requestRestore: (ServiceID) -> Void
    let requestConfirm: (ServicesSection.PendingAction) -> Void
    let requestUninstall: (ServiceID) -> Void
    let requestLogs: (ServiceID) -> Void
    let requestVPNDevices: (ServiceID) -> Void
    let onUpdate: (Deployment) -> Void
    @AppStorage private var expanded: Bool

    init(viewModel: DashboardViewModel, category: ServiceCategory, services: [any ManagedService],
         requestPassphrase: @escaping (ServiceID) -> Void,
         requestBackup: @escaping (ServiceID) -> Void,
         requestRestore: @escaping (ServiceID) -> Void,
         requestConfirm: @escaping (ServicesSection.PendingAction) -> Void,
         requestUninstall: @escaping (ServiceID) -> Void,
         requestLogs: @escaping (ServiceID) -> Void,
         requestVPNDevices: @escaping (ServiceID) -> Void,
         onUpdate: @escaping (Deployment) -> Void) {
        self.viewModel = viewModel
        self.category = category
        self.services = services
        self.requestPassphrase = requestPassphrase
        self.requestBackup = requestBackup
        self.requestRestore = requestRestore
        self.requestConfirm = requestConfirm
        self.requestUninstall = requestUninstall
        self.requestLogs = requestLogs
        self.requestVPNDevices = requestVPNDevices
        self.onUpdate = onUpdate
        _expanded = AppStorage(wrappedValue: Self.demoOpensCategory(services),
                               "serviceCategoryExpanded.\(viewModel.deployment.id).\(category.id)")
    }

    private static func demoOpensCategory(_ services: [any ManagedService]) -> Bool {
        #if DEBUG
        let asked = ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_SERVICE_SETTINGS"]
        return asked != nil && services.contains { $0.id.rawValue == asked }
        #else
        return false
        #endif
    }

    var body: some View {
        DisclosureGroup(isExpanded: Binding(
                get: { expanded },
                set: { newValue in withAnimation(.smooth) { expanded = newValue } }
            )) {
                ForEach(services, id: \.id) { service in
                    ServiceRow(viewModel: viewModel,
                               service: service,
                               requestPassphrase: requestPassphrase,
                               requestBackup: requestBackup,
                               requestRestore: requestRestore,
                               requestConfirm: requestConfirm,
                               requestUninstall: requestUninstall,
                               requestLogs: requestLogs,
                               requestVPNDevices: requestVPNDevices,
                               onUpdate: onUpdate)
                }
            } label: {
                HStack(spacing: 6) {
                    Label { Text(LocalizedStringKey(category.title)) } icon: { CategoryIcon(category: category) }
                    Text(verbatim: "\(services.count)")
                        .foregroundStyle(.secondary)
                    Spacer()
                    groupBadge
                }
                .appTourTarget(.serverApps)
            }
            .onReceive(AppNavigator.shared.$serviceScreen) { asked in
                guard let asked, asked.deploymentID == viewModel.deployment.id,
                      services.contains(where: { $0.id == asked.service }) else { return }
                expanded = true
            }
    }
}

extension ServiceCategoryRow {
    /// Traffic light for the services in this group
    @ViewBuilder
    var groupBadge: some View {
        let known = services.compactMap { Self.needsAttention(viewModel.serviceStatuses[$0.id] ?? .idle) }
        if !known.isEmpty {
            let failing = known.filter { $0 }.count
            Image(systemName: failing == 0 ? "checkmark.circle.fill" : HealthLevel.warning.systemImageName)
                .foregroundStyle(failing == 0 ? StatusColor.ok
                                 : failing == known.count ? StatusColor.critical : StatusColor.warning)
        }
    }

    /// Whether one service needs attention; nil while unknown
    static func needsAttention(_ status: Loadable<[ContainerStatus]>) -> Bool? {
        switch status {
        case .loaded(let containers): containers.isEmpty ? nil : containers.contains { $0.health != .ok }
        case .failed: true
        default: nil
        }
    }
}

/// One service, folded away by default
private struct ServiceRow: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let requestPassphrase: (ServiceID) -> Void
    let requestBackup: (ServiceID) -> Void
    let requestRestore: (ServiceID) -> Void
    let requestConfirm: (ServicesSection.PendingAction) -> Void
    let requestUninstall: (ServiceID) -> Void
    let requestLogs: (ServiceID) -> Void
    let requestVPNDevices: (ServiceID) -> Void
    let onUpdate: (Deployment) -> Void
    @AppStorage private var expanded: Bool
    @State private var showingSettings = false
    /// Whether the VPN devices row belongs here — see `VPNPlacement`
    @AppStorage(VPNDisplaySettings.placementKey)
    private var vpnPlacementRaw = VPNPlacement.both.rawValue
    #if DEBUG
    /// Set only by `GRYONIXNEXUS_DEMO_OPEN_MODELS` — the screenshot hook below
    @State private var openingModels = false
    #endif

    init(viewModel: DashboardViewModel, service: any ManagedService,
         requestPassphrase: @escaping (ServiceID) -> Void,
         requestBackup: @escaping (ServiceID) -> Void,
         requestRestore: @escaping (ServiceID) -> Void,
         requestConfirm: @escaping (ServicesSection.PendingAction) -> Void,
         requestUninstall: @escaping (ServiceID) -> Void,
         requestLogs: @escaping (ServiceID) -> Void,
         requestVPNDevices: @escaping (ServiceID) -> Void,
         onUpdate: @escaping (Deployment) -> Void) {
        self.viewModel = viewModel
        self.service = service
        self.requestPassphrase = requestPassphrase
        self.requestBackup = requestBackup
        self.requestRestore = requestRestore
        self.requestConfirm = requestConfirm
        self.requestUninstall = requestUninstall
        self.requestLogs = requestLogs
        self.requestVPNDevices = requestVPNDevices
        self.onUpdate = onUpdate
        _expanded = AppStorage(wrappedValue: false,
                               "serviceExpanded.\(viewModel.deployment.id).\(service.id.rawValue)")
    }

    var body: some View {
        Section {
            DisclosureGroup(isExpanded: Binding(
                get: { expanded },
                set: { newValue in withAnimation(.smooth(duration: 0.32)) { expanded = newValue } }
            )) {
                content
            } label: {
                header.appTourTarget(.serverApps)
            }
            .paneDestination(isPresented: $showingSettings) { settingsScreen }
            .onReceive(AppNavigator.shared.$serviceScreen) { asked in
                guard let asked, asked.deploymentID == viewModel.deployment.id, asked.service == service.id else { return }
                AppNavigator.shared.serviceScreen = nil
                showingSettings = true
            }
            #if DEBUG
            .task {
                let asked = ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_SERVICE_SETTINGS"]
                if asked == service.id.rawValue { showingSettings = true }
            }
            #endif
        }
    }

    private var header: some View {
        HStack {
            Label(viewModel.title(of: service), systemImage: service.systemImage)
                .font(.headline)
            Spacer()
            accessBadge
            healthBadge
        }
    }

    /// Shows who can reach the service
    @ViewBuilder
    private var accessBadge: some View {
        if viewModel.offersHomeOnly(service) || DashboardViewModel.mustStayPublic(service) {
            let mode = viewModel.accessMode(service.id)
            HStack(spacing: 3) {
                switch mode {
                case .homeOnly: Image(systemName: "house.fill")
                case .homeAndVPN:
                    Image(systemName: "house.fill")
                    Image(systemName: "lock.shield.fill")
                case .internet: Image(systemName: "globe")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(AccessModeText.title(mode)))
        }
    }

    @ViewBuilder
    private var healthBadge: some View {
        switch viewModel.serviceStatuses[service.id] ?? .idle {
        case .loaded(let containers):
            let unhealthy = containers.filter { $0.health != .ok }.count
            if containers.isEmpty {
                EmptyView()
            } else if unhealthy == 0 {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(StatusColor.ok)
            } else {
                Label {
                    Text(verbatim: "\(unhealthy)")
                } icon: {
                    Image(systemName: HealthLevel.warning.systemImageName)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(StatusColor.warning)
            }
        case .loading:
            ProgressView().controlSize(.small)
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var content: some View {
        let actions = service.actions(viewModel.deployment.serviceContext)
        CompactActionGroup(buttons(actions: actions))
            .listRowSeparator(.hidden)
            .padding(.vertical, 2)

        if service.id == .raspotify {
            SpeakerCardWarning(viewModel: viewModel) { showingSettings = true }
        }

        statusRows

        if actions.backup != nil {
            ServiceBackupsView(
                service: service,
                state: viewModel.serviceBackups[service.id] ?? .idle,
                load: { await viewModel.loadBackups(service) },
                download: { try await viewModel.downloadBackup(service, at: $0) },
                pathFor: { viewModel.backupPath(service, entry: $0) },
                delete: { await viewModel.deleteBackup(service, entry: $0) },
                copies: viewModel.preRestoreCopies[service.id] ?? [],
                deleteCopy: { await viewModel.deletePreRestoreCopy(service, copy: $0) }
            )
        }
    }

    @ViewBuilder
    private var settingsRows: some View {
        Section { identityRows }
        if viewModel.deployment.usesAgent {
            AppSettingsSections(viewModel: viewModel, service: service, onUpdate: onUpdate)
        }
        Section { linkRows }
        Section { addressRows }
        if service.id == AgentMailMigration.adminEngine, viewModel.deployment.usesAgent {
            Section {
                PaneLink {
                    EngineAdminView(viewModel: viewModel, service: service.id)
                } label: {
                    Label("Administrator login", systemImage: "key")
                }
            }
        }
        if AgentMailMigration.engines.contains(service.id), viewModel.deployment.usesAgent {
            Section {
                PaneLink {
                    MailMigrationView(viewModel: viewModel, oldEngine: service.id)
                } label: {
                    Label("Migrate mail", systemImage: "arrow.triangle.2.circlepath")
                }
            }
        }
    }

    @ViewBuilder
    private var identityRows: some View {
        ServiceNameRow(viewModel: viewModel, service: service)
            .task(id: service.id) {
                guard viewModel.deployment.usesAgent else { return }
                if let adopted = await viewModel.adoptServerDoh(service.id) { onUpdate(adopted) }
                await viewModel.probeServiceUsers(service.id.rawValue)
            }

        if viewModel.deployment.usesAgent {
            ServiceUsersLink(viewModel: viewModel, serviceID: service.id.rawValue,
                             name: viewModel.title(of: service))
        }
    }

    @ViewBuilder
    private var linkRows: some View {
        CompanionAppButton(
            service: service,
            webURL: viewModel.webSites.first { $0.id == service.id.rawValue }?.url)

        ServiceAdminButton(
            service: service,
            webURL: viewModel.webSites.first { $0.id == service.id.rawValue }?.url)

        if viewModel.mailEngine == service.id {
            PaneLink {
                MailboxesView(viewModel: viewModel)
            } label: {
                Label("Mailboxes", systemImage: "tray.full")
            }
        }

        if VPNClientProtocols.all.contains(service.id),
           VPNDisplaySettings.placement(from: vpnPlacementRaw).showsInsideServer,
           viewModel.vpnClientProtocols.contains(service.id) {
            Button {
                requestVPNDevices(service.id)
            } label: {
                Label("Devices", systemImage: "iphone.gen3")
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }

        if service.id == .liteLLM, viewModel.deployment.usesAgent,
           #available(macOS 15.0, *) {
            PaneLink {
                ModelKeysView(viewModel: viewModel)
            } label: {
                Label("API keys", systemImage: "key.horizontal")
            }
        }

        modelsLink

        if service.id == .minecraftJava, viewModel.deployment.usesAgent,
           #available(macOS 15.0, *) {
            PaneLink {
                ModsView(viewModel: viewModel, onUpdate: onUpdate)
            } label: {
                Label(AgentModOperations.slot(forFlavour: viewModel.deployment.serviceSettings.minecraftJavaFlavour) == .plugins
                      ? "Plugins" : "Mods",
                      systemImage: "puzzlepiece.extension")
            }
        }

        agentRows

        accessLinks
    }

    @ViewBuilder
    private var agentRows: some View {
        if service.id == .vaultwarden, viewModel.deployment.usesAgent {
            VaultwardenTwoFactorRow(deployment: viewModel.deployment)
        }

        if service.id == .shairportSync, viewModel.deployment.usesAgent {
            AirPlaySpeakerRow(viewModel: viewModel, onUpdate: onUpdate)
        }

        if service.id == .odio, viewModel.deployment.usesAgent {
            AudioHubRow(viewModel: viewModel)
        }

        if service.id == .uxplay, viewModel.deployment.usesAgent {
            AirPlayScreenRow(viewModel: viewModel, onUpdate: onUpdate)
        }

        if PackagedAudioService.named.contains(service.id), viewModel.deployment.usesAgent {
            SpeakerNameRow(viewModel: viewModel, service: service, onUpdate: onUpdate)
        }

        if service.id == .raspotify, viewModel.deployment.usesAgent {
            SpotifyOutputRow(viewModel: viewModel, service: service, onUpdate: onUpdate)
        }

        if PackagedAudioService.powering.contains(service.id), viewModel.deployment.usesAgent {
            ServicePowerRow(viewModel: viewModel, service: service, onUpdate: onUpdate)
        }
    }

    @ViewBuilder
    private var addressRows: some View {
        SiteAddressRow(viewModel: viewModel, service: service, onUpdate: onUpdate)

        HomeOnlyRow(viewModel: viewModel, service: service, onUpdate: onUpdate)
    }

    private var settingsScreen: some View {
        CardList { settingsRows }
            .navigationTitle(viewModel.title(of: service))
            .pendingRowEdits(viewModel.rowEdits)
    }

    @ViewBuilder
    private var accessLinks: some View {
        if viewModel.offersOpenAPI, !ServiceAPIGroups.groups(for: service.id).isEmpty {
            PaneLink {
                ServiceOpenAPIView(viewModel: viewModel, model: viewModel.openAPI,
                                   service: service.id, name: viewModel.title(of: service))
            } label: {
                Label("Access without the VPN", systemImage: "app.connected.to.app.below.fill")
            }
        }

        if service.id == .headscale, viewModel.managesMesh {
            PaneLink {
                MeshDevicesView(viewModel: viewModel)
            } label: {
                Label("Devices", systemImage: "laptopcomputer.and.iphone")
            }
        }

        if service.id == .tailscaleNode, viewModel.usesTailscaleAccount {
            Link(destination: DashboardViewModel.tailscaleDevicesURL) {
                Label("Devices", systemImage: "laptopcomputer.and.iphone")
            }
        }
    }

    @ViewBuilder
    private var modelsLink: some View {
        if service.id == .ollama, viewModel.deployment.usesAgent,
           #available(macOS 15.0, *) {
            PaneLink {
                ModelsView(viewModel: viewModel)
            } label: {
                Label("Models", systemImage: "shippingbox")
            }
            #if DEBUG
            .paneDestination(isPresented: $openingModels) {
                ModelsView(viewModel: viewModel)
            }
            .task {
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_MODELS"] != nil {
                    openingModels = true
                }
            }
            #endif
        }
    }

    private func buttons(actions: ServiceActions) -> [CompactAction] {
        var buttons: [CompactAction] = []
        if actions.start != nil {
            buttons.append(CompactAction("Start", systemImage: "play.fill") {
                Task { await viewModel.start(service) }
            })
        }
        if actions.stop != nil {
            buttons.append(CompactAction("Stop", systemImage: "stop.fill", role: .destructive) {
                requestConfirm(.init(kind: .stop, serviceID: service.id,
                                     displayName: viewModel.title(of: service)))
            })
        }
        if actions.restart != nil {
            buttons.append(CompactAction("Restart", systemImage: "arrow.clockwise") {
                requestConfirm(.init(kind: .restart, serviceID: service.id,
                                     displayName: viewModel.title(of: service)))
            })
        }
        if service.updateSpec(viewModel.deployment.serviceContext).flavour == .composePull {
            buttons.append(CompactAction("Update", systemImage: "arrow.down.circle") {
                requestConfirm(.init(kind: .update, serviceID: service.id,
                                     displayName: viewModel.title(of: service)))
            })
        }
        buttons.append(CompactAction("Settings", systemImage: "gearshape") {
            showingSettings = true
        })
        if canReadLogs {
            buttons.append(CompactAction("Logs", systemImage: "text.alignleft") {
                requestLogs(service.id)
            })
        }
        switch actions.backup {
        case .wrapperScript:
            buttons.append(CompactAction("Backup", systemImage: "externaldrive.badge.plus") {
                requestBackup(service.id)
            })
        case .encryptedVolume:
            buttons.append(CompactAction("Backup", systemImage: "lock.doc") {
                requestPassphrase(service.id)
            })
        case nil:
            break
        }
        if actions.restore != nil {
            buttons.append(CompactAction("Restore", systemImage: "clock.arrow.circlepath",
                                         role: .destructive) {
                requestRestore(service.id)
            })
        }
        buttons.append(CompactAction("Remove", systemImage: "trash", role: .destructive) {
            requestUninstall(service.id)
        })
        return buttons
    }

    private var canReadLogs: Bool {
        service.actions(viewModel.deployment.serviceContext).logs != nil
    }

    /// One friendly line, and the containers behind it
    @ViewBuilder
    private var statusRows: some View {
        switch viewModel.serviceStatuses[service.id] ?? .idle {
        case .loaded(let containers):
            CollapsibleContainerList(containers: containers) { container, action in
                Task { await viewModel.controlContainer(container, action: action, service: service) }
            }
        case .loading:
            LoadingPlaceholderRow(title: "Status")
        case .failed(let message):
            Label(message, systemImage: HealthLevel.critical.systemImageName)
                .font(.caption).foregroundStyle(StatusColor.critical)
        case .idle:
            Text("—").foregroundStyle(.secondary)
        }
    }
}
