/// Character sets and length for a generated password
public struct PasswordOptions: Equatable, Sendable {
    public static let lengthRange = 8...64
    public static let defaultLength = 20
    public static let uppercase = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    public static let lowercase = "abcdefghijklmnopqrstuvwxyz"
    public static let digits = "0123456789"
    public static let symbols = "!@#$%^&*()-_=+[]{};:,.?/~"
    public static let lookAlikes = "O0lI1"

    public enum CharacterSet: CaseIterable, Sendable {
        case uppercase, lowercase, digits, symbols
    }

    public private(set) var length: Int
    public private(set) var enabledSets: Set<CharacterSet>
    public var avoidLookAlikes: Bool

    public init(length: Int = defaultLength,
                sets: Set<CharacterSet> = Set(CharacterSet.allCases),
                avoidLookAlikes: Bool = false) {
        self.length = Self.clamp(length)
        self.enabledSets = sets.isEmpty ? [.lowercase] : sets
        self.avoidLookAlikes = avoidLookAlikes
    }

    public func isEnabled(_ set: CharacterSet) -> Bool { enabledSets.contains(set) }

    /// Returns false when it would leave no set enabled
    @discardableResult
    public mutating func setEnabled(_ set: CharacterSet, _ on: Bool) -> Bool {
        if on { enabledSets.insert(set); return true }
        guard enabledSets.contains(set), enabledSets.count > 1 else { return !enabledSets.contains(set) }
        enabledSets.remove(set)
        return true
    }

    /// Characters of one set after look-alike filtering
    public func characters(of set: CharacterSet) -> [Character] {
        let source: String
        switch set {
        case .uppercase: source = Self.uppercase
        case .lowercase: source = Self.lowercase
        case .digits: source = Self.digits
        case .symbols: source = Self.symbols
        }
        return source.filter { !avoidLookAlikes || !Self.lookAlikes.contains($0) }.map { $0 }
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, lengthRange.lowerBound), lengthRange.upperBound)
    }
}
