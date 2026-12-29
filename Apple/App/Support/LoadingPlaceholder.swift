import SwiftUI

/// Grey bar in place of an unread value
struct LoadingPlaceholder: View {
    var width: CGFloat = 64
    @State private var dimmed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Capsule()
            .fill(.quaternary)
            .frame(width: width, height: 10)
            .opacity(dimmed ? 0.45 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { dimmed = true }
            }
            .accessibilityLabel(Text("Loading…"))
    }
}

/// A titled row whose value is still loading
struct LoadingPlaceholderRow: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            LoadingPlaceholder()
        }
    }
}
