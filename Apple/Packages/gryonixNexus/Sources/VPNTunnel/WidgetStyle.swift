import Foundation

/// How the widgets look, as chosen in the app
public struct WidgetStyle: Codable, Sendable, Hashable {
    public enum Background: String, Codable, Sendable, CaseIterable {
        /// A soft wash of the accent colour
        case tinted
        /// The system's plain widget background
        case plain
        /// Dark, with the accent glowing in a corner
        case dark
    }

    public var background: Background
    /// The accent's name, as the app icon names it
    public var accent: String
    /// Whether each widget prints how old its numbers are
    public var showsUpdated: Bool
    /// Minutes between the widgets rereading the snapshot
    public var rereadMinutes: Int
    /// Whether the server widgets show the machine's name line
    public var showsMachine: Bool

    public static let rereadChoices = [5, 15, 30, 60]

    public static let standard = WidgetStyle(background: .tinted, accent: "Blue", showsUpdated: true,
                                             rereadMinutes: 15, showsMachine: true)

    public init(background: Background, accent: String, showsUpdated: Bool,
                rereadMinutes: Int, showsMachine: Bool) {
        self.background = background
        self.accent = accent
        self.showsUpdated = showsUpdated
        self.rereadMinutes = rereadMinutes
        self.showsMachine = showsMachine
    }
}

/// The style file in the shared container
public struct WidgetStyleStore: Sendable {
    private let file = SharedJSONFile<WidgetStyle>(name: "widget-style.json")

    public init() {}

    public func read() -> WidgetStyle {
        guard let style = file.read() else { return .standard }
        var checked = style
        if !WidgetStyle.rereadChoices.contains(checked.rereadMinutes) { checked.rereadMinutes = 15 }
        return checked
    }

    public func write(_ style: WidgetStyle) {
        _ = file.write(style)
    }
}
