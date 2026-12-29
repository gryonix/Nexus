import ServerControl
import SwiftUI

/// The words and symbols for an event
enum FleetEventText {
    static func headline(_ event: FleetEvent) -> String {
        switch event.kind {
        case .problemStarted: return started(event.serverProblem)
        case .problemCleared: return cleared(event.serverProblem)
        case .operationSucceeded, .operationFailed, .notification: return event.title ?? ""
        }
    }

    static func detail(_ event: FleetEvent) -> String? {
        switch event.kind {
        case .operationSucceeded: return UIL10n.string("Finished")
        case .operationFailed: return event.detail ?? UIL10n.string("Failed")
        default: return event.detail
        }
    }

    static func footnote(_ event: FleetEvent) -> String {
        let time = event.date.formatted(date: .abbreviated, time: .shortened)
        return event.server.isEmpty ? time : "\(event.server) · \(time)"
    }

    static func symbol(_ event: FleetEvent) -> String {
        switch event.kind {
        case .problemStarted: return "exclamationmark.triangle.fill"
        case .problemCleared: return "checkmark.circle.fill"
        case .operationSucceeded: return "checkmark.circle"
        case .operationFailed: return "xmark.octagon.fill"
        case .notification: return "bell.fill"
        }
    }

    static func tint(_ event: FleetEvent) -> Color {
        switch event.kind {
        case .problemStarted: return event.serverProblem == .updatesPending ? .blue : .orange
        case .problemCleared, .operationSucceeded: return .green
        case .operationFailed: return .red
        case .notification: return .accentColor
        }
    }

    private static func started(_ problem: ServerProblem?) -> String {
        switch problem {
        case .unreachable: return UIL10n.string("Stopped answering")
        case .diskAlmostFull: return UIL10n.string("Disk almost full")
        case .serviceDown: return UIL10n.string("A service stopped")
        case .updatesPending: return UIL10n.string("Updates are waiting")
        case nil: return ""
        }
    }

    private static func cleared(_ problem: ServerProblem?) -> String {
        switch problem {
        case .unreachable: return UIL10n.string("Answering again")
        case .diskAlmostFull: return UIL10n.string("Disk has room again")
        case .serviceDown: return UIL10n.string("Services are running again")
        case .updatesPending: return UIL10n.string("Updates installed")
        case nil: return ""
        }
    }
}
