import SwiftUI

/// A page opened from a screen's menu
struct MenuPageSheet<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @PaneDismiss private var dismiss

    var body: some View {
        PaneStack {
            content()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}

/// Server list: problem tiles and card look together
struct ServerCardsLookView: View {
    @AppStorage(ProblemSummaryMode.key) private var problemSummaryRaw = ""
    @AppStorage(ServerProblemCards.hiddenKey) private var hiddenTiles = ""
    @AppStorage(MetricsDisplaySettings.cardColumnsKey)
    private var cardColumnsRaw = ServerCardColumns.one.rawValue

    var body: some View {
        Form {
            PaneLink {
                AppearanceProblemSummaryView()
            } label: {
                LabeledContent {
                    Text(verbatim: AppearanceProblemSummaryView.summary(
                        mode: ProblemSummaryMode.stored(problemSummaryRaw), hiddenRaw: hiddenTiles))
                } label: {
                    Label("Problem summary", systemImage: "square.grid.4x3.fill")
                }
            }
            PaneLink {
                AppearanceCardsView()
            } label: {
                LabeledContent {
                    Text(MetricsDisplaySettings.cardColumns(from: cardColumnsRaw).cardSize.localizedName)
                } label: {
                    Label("Server cards", systemImage: "rectangle.grid.1x2")
                }
            }
        }
        #if os(macOS)
        .groupedForm()
        #endif
        .screenTitle("Card look")
    }
}
