import ServiceCatalog

/// Who may reach a service
public enum AccessMode: String, CaseIterable, Sendable {
    case homeOnly
    case homeAndVPN
    case internet

    public init(homeOnly: Bool, noVPN: Bool) {
        self = !homeOnly ? .internet : (noVPN ? .homeOnly : .homeAndVPN)
    }

    public init(_ id: ServiceID, in deployment: Deployment) {
        self.init(homeOnly: deployment.homeOnlyServices.contains(id), noVPN: deployment.homeOnlyNoVPN.contains(id))
    }

    public var isClosedToInternet: Bool { self != .internet }

    /// The deployment with this service's switches set to the mode
    public func applied(to id: ServiceID, in deployment: Deployment) -> Deployment {
        var changed = deployment
        if isClosedToInternet { changed.homeOnlyServices.insert(id) } else { changed.homeOnlyServices.remove(id) }
        if self == .homeOnly { changed.homeOnlyNoVPN.insert(id) } else { changed.homeOnlyNoVPN.remove(id) }
        return changed
    }
}
