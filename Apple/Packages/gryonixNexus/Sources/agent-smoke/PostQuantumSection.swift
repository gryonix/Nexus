import AgentClient
import Foundation

/// Switches quantum-safe HTTPS off and back on
@available(macOS 15.0, *)
func postQuantumSection(_ agent: AgentClient, report: Report) async throws {
    let start = try await agent.getPostQuantum()
    report.observe("GetPostQuantum", "https \(start.https), openvpn \(start.openvpn), installed \(start.openvpnInstalled)")
    do {
        _ = try await agent.setPostQuantum(channel: "telnet", on: true)
        report.check("SetPostQuantum refuses an unknown channel", false, "it answered instead")
    } catch {
        report.check("SetPostQuantum refuses an unknown channel", rpcCode(error) == "invalid_argument",
                     "\(rpcCode(error) ?? "?"): \(rpcMessage(error))")
    }
    let off = try await agent.setPostQuantum(channel: "https", on: false)
    report.check("SetPostQuantum turns HTTPS off", !off.https)
    if ProcessInfo.processInfo.environment["AGENT_PQ_HOLD_OFF"] == "1" { return }
    let on = try await agent.setPostQuantum(channel: "https", on: true)
    report.check("SetPostQuantum turns HTTPS back on", on.https)
    let read = try await agent.getPostQuantum()
    report.check("GetPostQuantum reads HTTPS on", read.https)
}
