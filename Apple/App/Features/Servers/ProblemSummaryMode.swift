import Foundation
import ServerControl
import SwiftUI

/// When the problem tiles above the servers are shown
enum ProblemSummaryMode: String, CaseIterable, Identifiable {
    case always
    case problems
    case never

    static let key = "servers.problemSummary.mode"

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .always: return "Always"
        case .problems: return "Only when there is a problem"
        case .never: return "Never"
        }
    }

    /// Stored choice, else the old on/off switch, else problems
    static func resolve(raw: String, legacyShown: Bool?) -> ProblemSummaryMode {
        if let mode = ProblemSummaryMode(rawValue: raw) { return mode }
        switch legacyShown {
        case true?: return .always
        case false?: return .never
        case nil: return .problems
        }
    }

    static func stored(_ raw: String, defaults: UserDefaults = .standard) -> ProblemSummaryMode {
        resolve(raw: raw, legacyShown: defaults.object(forKey: ServerProblemCards.shownKey) as? Bool)
    }

    /// Tiles drawn for this mode
    func tiles(enabled: [ServerProblem], counts: [ServerProblem: Int],
               selection: ServerProblem?) -> [ServerProblem] {
        switch self {
        case .always: return enabled
        case .never: return []
        case .problems:
            return enabled.filter { (counts[$0] ?? 0) > 0 || $0 == selection }
        }
    }
}
