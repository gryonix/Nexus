import AgentClient
import ServerControl

extension DashboardViewModel {
    /// Removes a hand-made container
    func removeForeignContainer(_ name: String) async -> Bool {
        do {
            _ = try await serviceUsersCall { try await $0.removeForeignContainer(name: name) }
            return true
        } catch {
            return false
        }
    }
}
