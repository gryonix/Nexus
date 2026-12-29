import Foundation
import ServerControl
import ServiceCatalog

/// Matches a server by name, address, service or site
enum ServerSearch {
    static func matches(_ deployment: Deployment, query: String) -> Bool {
        let wanted = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty else { return true }
        return terms(deployment).contains { $0.localizedCaseInsensitiveContains(wanted) }
    }

    /// Every text a search looks at
    static func terms(_ deployment: Deployment) -> [String] {
        var terms = [deployment.name, deployment.domain, deployment.entry.host]
        terms += deployment.additionalDomains + deployment.tags
        let context = deployment.serviceContext
        for id in deployment.services {
            guard let service = ServiceRegistry.service(id) else { continue }
            terms.append(service.displayName)
            if let site = service.webIngress(context)?.hostname { terms.append(site) }
        }
        return terms.filter { !$0.isEmpty }
    }
}
