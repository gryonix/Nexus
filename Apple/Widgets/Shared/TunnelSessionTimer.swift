import SwiftUI

struct TunnelSessionTimer: View {
    let since: Date
    var font: Font = .body.monospacedDigit()
    /// A bound keeps the timer's reserved width sane
    static let longestShown: TimeInterval = 10_000 * 3600 - 1

    var body: some View {
        Text(timerInterval: since...since.addingTimeInterval(Self.longestShown), countsDown: false)
            .font(font)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}
