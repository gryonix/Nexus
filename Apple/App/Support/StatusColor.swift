import SwiftUI

/// One colour per state, shared by every screen
enum StatusColor {
    static let ok = Color.green
    static let warning = Color.orange
    static let critical = Color.red
    static let offline = Color.gray
}
