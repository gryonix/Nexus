import Foundation

/// How big one server's card is drawn in the list
public enum ServerCardSize: String, Codable, Sendable, CaseIterable, Identifiable {
    case wide
    /// Half width, so two can share a row
    case compact

    public var id: String { rawValue }
}

/// How much one server's card shows
public enum ServerCardDensity: String, Codable, Sendable, CaseIterable, Identifiable {
    /// Every reading on its own row, traffic underneath
    case large
    /// Four readings side by side
    case small

    public var id: String { rawValue }
}
