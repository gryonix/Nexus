/// Cryptographically random password generation
public enum PasswordGenerator {
    public static func generate(_ options: PasswordOptions = PasswordOptions()) -> String {
        var rng = SystemRandomNumberGenerator()
        return generate(options, using: &rng)
    }

    public static func generate<G: RandomNumberGenerator>(_ options: PasswordOptions,
                                                          using rng: inout G) -> String {
        let pools = PasswordOptions.CharacterSet.allCases
            .filter { options.isEnabled($0) }
            .map { options.characters(of: $0) }
        let all = pools.flatMap { $0 }
        var chars = pools.map { pick(from: $0, using: &rng) }
        while chars.count < options.length { chars.append(pick(from: all, using: &rng)) }
        shuffle(&chars, using: &rng)
        return String(chars)
    }

    private static func pick<G: RandomNumberGenerator>(from pool: [Character],
                                                       using rng: inout G) -> Character {
        pool[Int(rng.next(upperBound: UInt64(pool.count)))]
    }

    private static func shuffle<G: RandomNumberGenerator>(_ chars: inout [Character],
                                                          using rng: inout G) {
        guard chars.count > 1 else { return }
        for i in stride(from: chars.count - 1, to: 0, by: -1) {
            chars.swapAt(i, Int(rng.next(upperBound: UInt64(i + 1))))
        }
    }
}
