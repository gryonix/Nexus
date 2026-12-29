#if os(iOS)
import UIKit

/// Squarish phone screens have room for a second column
@MainActor
enum WideScreen {
    /// The window's own size, which the keyboard does not shrink
    static var windowSize: CGSize? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .keyWindow?.bounds.size
    }

    static func applies(to size: CGSize) -> Bool {
        guard UIDevice.current.userInterfaceIdiom == .phone, size.width > 0 else { return false }
        return size.height / size.width < 1.7
    }
}
#endif
