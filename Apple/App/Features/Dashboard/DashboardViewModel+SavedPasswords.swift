import AgentClient
import Foundation
import ServerControl

/// Saves a password into the Login & Passwords vault
extension DashboardViewModel {
    var savedPasswordsHostKey: String {
        guard let node = deployment.nodes.first else { return "single" }
        return Self.installReportKey(for: node, in: deployment)
    }

    func savePasswordToVault(_ entry: Gryonixnexusd_V1_VaultEntry) async -> Bool {
        let deploymentID = deployment.id
        let stored = await Task.detached(priority: .userInitiated) {
            AccessCredentialStore(deploymentID: deploymentID).add(entry)
        }.value
        guard deployment.usesAgent, #available(macOS 15.0, iOS 18.0, *) else { return stored }
        return await AccessVault.push([entry], deployment: deployment) || stored
    }

    func saveServiceUserPassword(serviceName: String, login: String, password: String) async -> Bool {
        let entry = AccessVaultEntry.serviceUser(host: savedPasswordsHostKey, serviceName: serviceName,
                                                 login: login, password: password,
                                                 at: Date(), writer: DeviceIdentity.uid)
        return await savePasswordToVault(entry)
    }

    func saveMailboxPasswordToVault(address: String, password: String) async -> Bool {
        let entry = AccessVaultEntry.mailbox(host: savedPasswordsHostKey, address: address, password: password,
                                             at: Date(), writer: DeviceIdentity.uid)
        return await savePasswordToVault(entry)
    }
}
