#if os(iOS)
import SwiftUI

/// Keeps island content clear of its rounded sides
enum IslandLayout {
    static let inset: CGFloat = 8
    static let stopDiameter: CGFloat = 40
}

/// The round stop button on the island's right
struct IslandStopButton<Intent: View>: View {
    let isArmed: Bool
    let tint: Color
    @ViewBuilder let wrap: (AnyView) -> Intent

    var body: some View {
        wrap(AnyView(face))
    }

    private var face: some View {
        ZStack {
            Circle()
                .fill(isArmed ? Color.red : tint.opacity(0.22))
            Image(systemName: "stop.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(isArmed ? Color.white : tint)
        }
        .frame(width: IslandLayout.stopDiameter, height: IslandLayout.stopDiameter)
        .accessibilityLabel(Text(isArmed ? "Tap again to stop" : "Stop"))
    }
}
#endif
