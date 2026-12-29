import SwiftUI
#if os(iOS) || os(tvOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

@MainActor
enum Haptics {
    static let settingKey = "haptics.enabled"
    static let levelKey = "haptics.level"

    /// How much the app vibrates
    enum Level: String, CaseIterable, Identifiable {
        case all, important, off

        var id: String { rawValue }

        var title: LocalizedStringKey {
            switch self {
            case .all: return "All"
            case .important: return "Important only"
            case .off: return "Off"
            }
        }
    }

    static var level: Level {
        get {
            let defaults = UserDefaults.standard
            if let raw = defaults.string(forKey: levelKey), let stored = Level(rawValue: raw) { return stored }
            return defaults.object(forKey: settingKey) as? Bool ?? true ? .all : .off
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: levelKey)
            UserDefaults.standard.set(newValue != .off, forKey: settingKey)
        }
    }

    static var isEnabled: Bool { level != .off }

    static func allows(_ feel: Feel) -> Bool {
        switch level {
        case .all: return true
        case .important: return feel.isImportant
        case .off: return false
        }
    }

    /// What a moment feels like
    enum Feel: Equatable {
        /// An ordinary button
        case tap
        /// A button that destroys something
        case weighty
        /// An operation finished, or refused
        case success
        case failure
        /// A choice changed: a switch, a picker, a page
        case selection

        var isImportant: Bool {
            switch self {
            case .weighty, .success, .failure: return true
            case .tap, .selection: return false
            }
        }
    }

    /// What a button's role feels like
    static func feel(forRole role: ButtonRole?) -> Feel {
        role == .destructive ? .weighty : .tap
    }

    static func play(_ feel: Feel) {
        guard allows(feel) else { return }
        #if os(iOS)
        switch feel {
        case .selection:
            selector.selectionChanged()
            selector.prepare()
        case .tap:
            impact(.light).impactOccurred()
        case .weighty:
            impact(.rigid).impactOccurred()
        case .success:
            notifier.notificationOccurred(.success)
        case .failure:
            notifier.notificationOccurred(.error)
        }
        #elseif os(macOS)
        let pattern: NSHapticFeedbackManager.FeedbackPattern
        switch feel {
        case .tap, .success: pattern = .generic
        case .selection: pattern = .alignment
        case .weighty, .failure: pattern = .levelChange
        }
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        #endif
    }

    #if os(iOS)
    private static var generators: [UIImpactFeedbackGenerator.FeedbackStyle: UIImpactFeedbackGenerator] = [:]
    private static let notifier = UINotificationFeedbackGenerator()
    private static let selector = UISelectionFeedbackGenerator()

    private static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) -> UIImpactFeedbackGenerator {
        if let existing = generators[style] {
            defer { existing.prepare() }
            return existing
        }
        let generator = UIImpactFeedbackGenerator(style: style)
        generators[style] = generator
        generator.prepare()
        return generator
    }
    #endif
}

/// The one place a press becomes a buzz
struct HapticButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HapticButton(configuration: configuration)
    }
}

private struct HapticButton: View {
    let configuration: PrimitiveButtonStyleConfiguration

    @State private var isPressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(role: configuration.role) {
            Haptics.play(Haptics.feel(forRole: configuration.role))
            configuration.trigger()
        } label: {
            configuration.label
        }
        .buttonStyle(.automatic)
        .scaleEffect(isPressed && !reduceMotion ? 0.96 : 1)
        .opacity(isPressed ? 0.75 : 1)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isPressed)
        #if !os(tvOS)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let moved = max(abs(value.translation.width),
                                    abs(value.translation.height))
                    isPressed = moved < 10
                }
                .onEnded { _ in isPressed = false }
        )
        #endif
    }
}
