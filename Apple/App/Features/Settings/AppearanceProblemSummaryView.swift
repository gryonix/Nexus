import ServerControl
import SwiftUI

/// Appearance → Problem summary: the tiles above the servers
struct AppearanceProblemSummaryView: View {
    @AppStorage(ProblemSummaryMode.key) private var modeRaw = ""
    @AppStorage(ServerProblemCards.hiddenKey) private var hiddenRaw = ""

    var body: some View {
        Form {
            Section {
                WrappingPicker("Show problem summary", selection: modeBinding) {
                    ForEach(ProblemSummaryMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            } footer: {
                Text("Tiles above the servers that count unreachable machines, full disks, stopped services and pending updates in the chosen group.")
            }
            if ProblemSummaryMode.stored(modeRaw) != .never {
                Section("Tiles") {
                    ForEach(ServerProblem.allCases, id: \.self) { problem in
                        Toggle(ServerProblemCards.title(problem), isOn: binding(problem))
                    }
                }
            }
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("Problem summary")
        .raisedNavigationTitle()
    }

    private var modeBinding: Binding<ProblemSummaryMode> {
        Binding { ProblemSummaryMode.stored(modeRaw) } set: { modeRaw = $0.rawValue }
    }

    private func binding(_ problem: ServerProblem) -> Binding<Bool> {
        Binding {
            ServerProblemCards.visible(hiddenRaw: hiddenRaw).contains(problem)
        } set: { on in
            hiddenRaw = ServerProblemCards.hiddenRaw(hiddenRaw, problem: problem, shown: on)
        }
    }

    /// The value shown on the Appearance row
    static func summary(mode: ProblemSummaryMode, hiddenRaw: String) -> String {
        guard mode != .never else { return UIL10n.string("Off") }
        let count = ServerProblemCards.visible(hiddenRaw: hiddenRaw).count
        return "\(count)/\(ServerProblem.allCases.count)"
    }
}
