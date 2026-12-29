import Foundation

/// What the agent keeps for one service's access
public struct ServiceAccessReport: Equatable, Sendable {
    public let service: String
    public let inSync: Bool
    /// Ids of what differs: guard, vpn_rule, ports, local_name
    public let problems: [String]
    /// The .local name of each site, by public host
    public let localNames: [String: String]

    public init(service: String, inSync: Bool, problems: [String], localNames: [String: String]) {
        self.service = service
        self.inSync = inSync
        self.problems = problems
        self.localNames = localNames
    }

    init(_ wire: Gryonixnexusd_V1_ServiceAccess) {
        self.init(service: wire.service, inSync: wire.inSync, problems: wire.problems,
                  localNames: Dictionary(wire.localNames.map { ($0.host, $0.alias) }) { first, _ in first })
    }
}
