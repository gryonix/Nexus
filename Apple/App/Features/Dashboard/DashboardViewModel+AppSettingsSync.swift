import AgentClient
import Foundation
import ServerControl
import ServiceCatalog

extension DashboardViewModel {
    /// Takes the settings the server applied over this copy
    @available(macOS 15.0, *)
    func syncAppSettings(_ client: AgentClient) async {
        guard let values = try? await client.getAppSettings() else { return }
        let next = Self.adopting(values, into: deployment)
        guard next != deployment else { return }
        replaceDeployment(next)
        onDeploymentCorrected?(next)
    }

    /// The deployment with the server's known, non-secret values
    static func adopting(_ values: [String: String], into deployment: Deployment) -> Deployment {
        var next = deployment
        for (key, value) in values {
            guard let setting = AppSettingRegistry.setting(key: key), !setting.isSecret,
                  next.serviceSettings.value(of: setting) != value else { continue }
            next.serviceSettings.set(setting, to: value)
        }
        return next
    }
}
