import AgentClient
import Foundation
import MailRecipe
import ServerControl
import ServiceCatalog

extension DashboardViewModel {
    /// The server's switchable quantum-safe channels; nil on older agents
    func loadPostQuantum() async -> Gryonixnexusd_V1_PostQuantumState? {
        guard #available(macOS 15.0, *), deployment.usesAgent,
              let runner = try? await session(),
              let client = try? await AgentConnection.client(deployment: deployment, runner: runner) else { return nil }
        let gate = agentGate
        return try? await gate.withSlot { try await client.getPostQuantum() }
    }

    /// Switches one channel; the error is shown and nil returned
    func setPostQuantum(channel: String, on: Bool) async -> Gryonixnexusd_V1_PostQuantumState? {
        do {
            guard #available(macOS 15.0, *) else { return nil }
            let runner = try await session()
            let client = try await AgentConnection.client(deployment: deployment, runner: runner)
            let gate = agentGate
            return try await gate.withSlot { try await client.setPostQuantum(channel: channel, on: on) }
        } catch {
            quickActionResult = QuickActionResult(message: Self.message(for: error), isError: true)
            return nil
        }
    }
}
