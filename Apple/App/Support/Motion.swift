import SwiftUI
#if os(iOS) || os(tvOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Animations that respect Reduce Motion
@MainActor
enum Motion {
    /// For values that change on their own
    static var live: Animation? {
        #if os(macOS)
        nil
        #else
        reducesMotion ? nil : .snappy(duration: 0.35)
        #endif
    }

    static var reducesMotion: Bool {
        #if os(iOS) || os(tvOS)
        UIAccessibility.isReduceMotionEnabled
        #elseif os(macOS)
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #else
        false
        #endif
    }
}
