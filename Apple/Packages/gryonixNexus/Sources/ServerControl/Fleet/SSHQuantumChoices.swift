import Foundation

/// Hosts that keep SSH on the classical exchange
public enum SSHQuantumChoices {
    private final class Box: @unchecked Sendable {
        private let lock = NSLock()
        private var classical: Set<String> = []

        func isEnabled(_ host: String) -> Bool {
            lock.withLock { !classical.contains(host.lowercased()) }
        }

        func set(_ enabled: Bool, _ hosts: [String]) {
            lock.withLock {
                for host in hosts.map({ $0.lowercased() }) {
                    if enabled { classical.remove(host) } else { classical.insert(host) }
                }
            }
        }

        func replace(with hosts: Set<String>) {
            lock.withLock { classical = hosts }
        }
    }

    private static let box = Box()

    public static func isEnabled(forHost host: String) -> Bool { box.isEnabled(host) }

    public static func setEnabled(_ enabled: Bool, forHosts hosts: [String]) { box.set(enabled, hosts) }

    /// Follows the saved list: every server that turned it off
    public static func adopt(_ deployments: [Deployment]) {
        let off = deployments.filter { !$0.isPostQuantumSSHOn }.flatMap(\.sshHostNames).map { $0.lowercased() }
        box.replace(with: Set(off))
    }
}
