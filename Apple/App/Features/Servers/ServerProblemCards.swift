import ServerControl
import ServiceCatalog
import SwiftUI

/// Counts of servers by problem; a tap filters the list
struct ServerProblemCards: View {
    let counts: [ServerProblem: Int]
    @Binding var selection: ServerProblem?
    var explain: ((ServerProblem) -> Void)?
    @ObservedObject private var modules = ModuleSettings.shared
    @AppStorage(ProblemSummaryMode.key) private var modeRaw = ""
    @AppStorage(Self.hiddenKey) private var hiddenRaw = ""

    static let shownKey = "servers.problemSummary"
    static let hiddenKey = "servers.problemSummary.hidden"

    /// Tiles switched on, in enum order
    static func visible(hiddenRaw: String) -> [ServerProblem] {
        let hidden = Set(hiddenRaw.split(separator: ",").map(String.init))
        return ServerProblem.allCases.filter { !hidden.contains($0.rawValue) }
    }

    /// The stored value with one tile switched
    static func hiddenRaw(_ raw: String, problem: ServerProblem, shown: Bool) -> String {
        var hidden = Set(raw.split(separator: ",").map(String.init))
        if shown { hidden.remove(problem.rawValue) } else { hidden.insert(problem.rawValue) }
        return ServerProblem.allCases.map(\.rawValue).filter(hidden.contains).joined(separator: ",")
    }

    var body: some View {
        let tiles = ProblemSummaryMode.stored(modeRaw).tiles(
            enabled: Self.visible(hiddenRaw: hiddenRaw), counts: counts, selection: selection)
        if !tiles.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(tiles, id: \.self) { problem in
                        card(problem)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if modules.isOn(.ai), let explain, let selection {
                    Button { explain(selection) } label: {
                        Label("Explain", systemImage: "sparkles")
                    }
                    .secondaryActionButtonStyle()
                }
            }
        }
    }

    private func card(_ problem: ServerProblem) -> some View {
        let count = counts[problem] ?? 0
        let chosen = selection == problem
        return Button {
            selection = chosen ? nil : problem
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(count)").font(.title2.weight(.semibold))
                Text(Self.title(problem)).font(.caption)
                    .lineLimit(Self.isOneWord(problem) ? 1 : 2)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .tileFrame()
            .padding(10)
            .glassPanel(in: RoundedRectangle(cornerRadius: 12),
                        fallback: chosen ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12),
                        tint: chosen ? Color.accentColor.opacity(0.25) : nil)
            .foregroundStyle(count > 0 ? Self.tint(problem) : Color.secondary)
        }
        .buttonStyle(.plain)
        .disabled(count == 0 && !chosen)
    }

    /// One word shrinks instead of breaking mid-word
    private static func isOneWord(_ problem: ServerProblem) -> Bool {
        !UIL10n.string(titleKey(problem)).contains(" ")
    }

    static func title(_ problem: ServerProblem) -> LocalizedStringKey {
        LocalizedStringKey(titleKey(problem))
    }

    static func titleKey(_ problem: ServerProblem) -> String {
        switch problem {
        case .unreachable: return "Unreachable"
        case .diskAlmostFull: return "Disk almost full"
        case .serviceDown: return "Service down"
        case .updatesPending: return "Updates pending"
        }
    }

    private static func tint(_ problem: ServerProblem) -> Color {
        switch problem {
        case .unreachable, .serviceDown: return .red
        case .diskAlmostFull: return .orange
        case .updatesPending: return .blue
        }
    }
}

private extension View {
    /// Equal tiles; on the Mac, sized by their own text
    @ViewBuilder
    func tileFrame() -> some View {
        #if os(macOS)
        frame(maxWidth: .infinity, minHeight: 48, alignment: .topLeading)
        #else
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        #endif
    }
}
