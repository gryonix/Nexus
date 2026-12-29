import Foundation

/// Entropy-based password rating
public enum PasswordStrength: Equatable, Sendable {
    case weak, fair, good, strong

    public static let fairBits = 50.0
    public static let goodBits = 70.0
    public static let strongBits = 90.0
    public static let shortLength = 8
    public static let shortCapBits = 35.0
    public static let patternCharacterWeight = 0.25
    static let symbolPoolSize = 33.0

    /// Estimated bits of entropy, 0 for an empty password
    public static func entropyBits(_ password: String) -> Double {
        let chars = Array(password.unicodeScalars)
        guard !chars.isEmpty else { return 0 }
        let bits = effectiveLength(chars) * log2(Double(poolSize(chars)))
        return chars.count < shortLength ? min(bits, shortCapBits) : bits
    }

    /// Nil for an empty password
    public static func rate(_ password: String) -> PasswordStrength? {
        guard !password.isEmpty else { return nil }
        let bits = entropyBits(password)
        if bits >= strongBits { return .strong }
        if bits >= goodBits { return .good }
        if bits >= fairBits { return .fair }
        return .weak
    }

    private static func poolSize(_ chars: [Unicode.Scalar]) -> Int {
        var size = 0
        if chars.contains(where: { $0.value >= 97 && $0.value <= 122 }) { size += 26 }
        if chars.contains(where: { $0.value >= 65 && $0.value <= 90 }) { size += 26 }
        if chars.contains(where: { $0.value >= 48 && $0.value <= 57 }) { size += 10 }
        if chars.contains(where: { !isAlphanumericASCII($0) }) { size += Int(symbolPoolSize) }
        return size
    }

    private static func isAlphanumericASCII(_ c: Unicode.Scalar) -> Bool {
        (c.value >= 97 && c.value <= 122) || (c.value >= 65 && c.value <= 90)
            || (c.value >= 48 && c.value <= 57)
    }

    private static func effectiveLength(_ chars: [Unicode.Scalar]) -> Double {
        var total = 1.0
        for i in 1..<max(chars.count, 1) {
            let step = Int(chars[i].value) - Int(chars[i - 1].value)
            total += abs(step) <= 1 ? patternCharacterWeight : 1
        }
        return total
    }
}
