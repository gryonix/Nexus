import AgentClient
import ServerControl
import ServiceCatalog
import SwiftUI

typealias ServiceUser = Gryonixnexusd_V1_ServiceUser
typealias ServiceUserCapabilities = Gryonixnexusd_V1_UserCapabilities

extension DashboardViewModel {
    /// Runs one users call on the agent
    func serviceUsersCall<T: Sendable>(_ call: @escaping @Sendable (AgentClient) async throws -> T) async throws -> T {
        guard #available(macOS 15.0, *) else {
            throw ServerControlError.notConfigured(UIL10n.string("This needs a newer system."))
        }
        let runner = try await session()
        let client = try await AgentConnection.client(deployment: deployment, runner: runner)
        let gate = agentGate
        return try await gate.withSlot { try await call(client) }
    }
}

extension DashboardViewModel {
    /// Asks the agent once whether a service has manageable users
    func probeServiceUsers(_ serviceID: String) async {
        guard serviceUsersSupport[serviceID] == nil else { return }
        let caps = try? await serviceUsersCall { try await $0.userCapabilities(serviceID: serviceID) }
        serviceUsersSupport[serviceID] = caps?.supported ?? false
    }
}

/// The edits one user screen sends together
struct ServiceUserEdit {
    var password = ""
    var role: String
    var enabled: Bool
    var quotaBytes: Int64
}

@MainActor
final class ServiceUsersModel: ObservableObject {
    private let viewModel: DashboardViewModel
    let serviceID: String
    @Published private(set) var capabilities = ServiceUserCapabilities()
    @Published private(set) var users: [ServiceUser] = []
    @Published private(set) var loaded = false
    @Published private(set) var failure: String?
    @Published private(set) var refusal: String?
    @Published private(set) var refusalCode = ""
    @Published private(set) var savingToken = false

    init(viewModel: DashboardViewModel, serviceID: String) {
        self.viewModel = viewModel
        self.serviceID = serviceID
    }

    func savePassword(login: String, password: String) async -> Bool {
        let name = ServiceRegistry.service(ServiceID(rawValue: serviceID))?.displayName ?? serviceID
        return await viewModel.saveServiceUserPassword(serviceName: name, login: login, password: password)
    }

    func user(_ id: String) -> ServiceUser? { users.first { $0.id == id } }

    func load() async {
        let id = serviceID
        do {
            capabilities = try await viewModel.serviceUsersCall { try await $0.userCapabilities(serviceID: id) }
            let list = try await viewModel.serviceUsersCall { try await $0.listServiceUsers(serviceID: id) }
            accept(list)
            failure = nil
        } catch {
            failure = DashboardViewModel.message(for: error)
        }
        loaded = true
    }

    func create(_ request: Gryonixnexusd_V1_CreateServiceUserRequest) async -> Bool {
        var asked = request
        asked.serviceID = serviceID
        let sent = asked
        return await perform { try await $0.createServiceUser(sent) }
    }

    func delete(_ user: ServiceUser) async -> Bool {
        let (id, target) = (serviceID, user.id)
        return await perform { try await $0.deleteServiceUser(serviceID: id, userID: target) }
    }

    func apply(_ edit: ServiceUserEdit, to user: ServiceUser) async {
        let (id, target) = (serviceID, user.id)
        if !edit.password.isEmpty {
            let password = edit.password
            guard await perform({ try await $0.setServiceUserPassword(serviceID: id, userID: target, password: password) }) else { return }
        }
        if edit.role != user.role {
            let role = edit.role
            guard await perform({ try await $0.setServiceUserRole(serviceID: id, userID: target, role: role) }) else { return }
        }
        if edit.enabled != user.enabled {
            let enabled = edit.enabled
            guard await perform({ try await $0.setServiceUserEnabled(serviceID: id, userID: target, enabled: enabled) }) else { return }
        }
        if edit.quotaBytes != user.quotaBytes {
            let bytes = edit.quotaBytes
            _ = await perform { try await $0.setServiceUserQuota(serviceID: id, userID: target, quotaBytes: bytes) }
        }
    }

    private func perform(_ call: @escaping @Sendable (AgentClient) async throws -> Gryonixnexusd_V1_ServiceUserList) async -> Bool {
        do {
            let list = try await viewModel.serviceUsersCall(call)
            accept(list)
            failure = nil
            return list.refusal.isEmpty
        } catch {
            failure = DashboardViewModel.message(for: error)
            return false
        }
    }

    var asksForToken: Bool {
        capabilities.note == "admin_token" && ["needs_admin_token", "admin_login_failed"].contains(refusalCode)
    }

    func saveToken(_ token: String) async -> Bool {
        let id = serviceID
        savingToken = true
        defer { savingToken = false }
        return await perform { try await $0.setServiceAdminToken(serviceID: id, token: token) }
    }

    private func accept(_ list: Gryonixnexusd_V1_ServiceUserList) {
        if list.refusal.isEmpty || !list.users.isEmpty { users = list.users }
        refusalCode = list.refusal
        refusal = list.refusal.isEmpty ? nil : ServiceUsersRefusal.text(list.refusal)
    }
}

/// What to tell the user for each refusal code
enum ServiceUsersRefusal {
    static func text(_ code: String) -> String {
        switch code {
        case "not_installed": return UIL10n.string("This service is not installed on this server.")
        case "not_supported": return UIL10n.string("This service cannot manage users from the app.")
        case "invalid_login": return UIL10n.string("A user name may use letters, digits and . _ @ - only, up to 64 characters.")
        case "invalid_role": return UIL10n.string("That role does not exist for this service.")
        case "invalid_email": return UIL10n.string("The e-mail address is not valid.")
        case "invalid_name": return UIL10n.string("The display name is not valid.")
        case "invalid_quota": return UIL10n.string("The storage limit is not valid.")
        case "empty_password": return UIL10n.string("Enter a password.")
        case "invalid_password": return UIL10n.string("The password must be 8 to 128 characters long.")
        case "cannot_remove_admin": return UIL10n.string("The app signs in with this account, so it cannot be removed, switched off or made a regular user.")
        case "unknown_user": return UIL10n.string("This user no longer exists.")
        case "service_timeout": return UIL10n.string("The service did not answer in time. Try again.")
        case "service_down": return UIL10n.string("The service is not running. Start it and try again.")
        case "needs_admin_token": return UIL10n.string("The app cannot use the admin token of this service. Put the plain token in the service's .env file on the server.")
        case "admin_not_set_up": return UIL10n.string("Save the admin login and password of this service in Login & Passwords under the service's name, then try again.")
        case "admin_login_failed": return UIL10n.string("The saved admin login was refused by the service. Check the e-mail and password in Login & Passwords.")
        default: return UIL10n.string("The service refused the change.")
        }
    }
}
