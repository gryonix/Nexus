import Foundation
import ServerControl

/// One thing that happened to a server
struct FleetEvent: Codable, Identifiable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case problemStarted = "problem_started"
        case problemCleared = "problem_cleared"
        case operationSucceeded = "operation_succeeded"
        case operationFailed = "operation_failed"
        case notification
    }

    var id = UUID()
    var date: Date
    var kind: Kind
    var server: String
    var serverID: UUID?
    var problem: String?
    var title: String?
    var detail: String?

    var serverProblem: ServerProblem? { problem.flatMap(ServerProblem.init(rawValue:)) }
}

/// Turns changes in server health into events
enum FleetEventDetector {
    typealias Baseline = [UUID: Set<ServerProblem>]

    /// Events since the baseline, and the baseline to keep
    static func changes(from baseline: Baseline, to facts: [ServerHealthFacts],
                        names: [UUID: String], at date: Date) -> ([FleetEvent], Baseline) {
        var events: [FleetEvent] = []
        var next = baseline
        for fact in facts {
            let now = fact.problems
            defer { next[fact.id] = now }
            guard let before = baseline[fact.id] else { continue }
            let name = names[fact.id] ?? ""
            for problem in ServerProblem.allCases where now.contains(problem) != before.contains(problem) {
                events.append(FleetEvent(date: date, kind: now.contains(problem) ? .problemStarted : .problemCleared,
                                         server: name, serverID: fact.id, problem: problem.rawValue))
            }
        }
        return (events, next)
    }

    /// Newest first, at most a month and a cap
    static func pruned(_ events: [FleetEvent], now: Date, keepDays: Int = 30, cap: Int = 500) -> [FleetEvent] {
        let oldest = now.addingTimeInterval(-Double(keepDays) * 86_400)
        return Array(events.filter { $0.date >= oldest }.sorted { $0.date > $1.date }.prefix(cap))
    }
}
