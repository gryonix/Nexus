import XCTest
@testable import gryonixNexusCore

final class PasswordGeneratorTests: XCTestCase {
    func testLengthIsClamped() {
        XCTAssertEqual(PasswordOptions(length: 3).length, 8)
        XCTAssertEqual(PasswordOptions(length: 500).length, 64)
        XCTAssertEqual(PasswordOptions().length, 20)
    }

    func testGeneratedLengthMatches() {
        for length in [8, 20, 64] {
            let options = PasswordOptions(length: length)
            XCTAssertEqual(PasswordGenerator.generate(options).count, length)
        }
    }

    func testEveryEnabledSetAppears() {
        let options = PasswordOptions(length: 8)
        for _ in 0..<300 {
            let password = PasswordGenerator.generate(options)
            XCTAssertTrue(password.contains { PasswordOptions.uppercase.contains($0) })
            XCTAssertTrue(password.contains { PasswordOptions.lowercase.contains($0) })
            XCTAssertTrue(password.contains { PasswordOptions.digits.contains($0) })
            XCTAssertTrue(password.contains { PasswordOptions.symbols.contains($0) })
        }
    }

    func testDisabledSetNeverAppears() {
        var options = PasswordOptions(length: 40)
        options.setEnabled(.symbols, false)
        options.setEnabled(.digits, false)
        for _ in 0..<100 {
            let password = PasswordGenerator.generate(options)
            XCTAssertFalse(password.contains { PasswordOptions.symbols.contains($0) })
            XCTAssertFalse(password.contains { PasswordOptions.digits.contains($0) })
        }
    }

    func testLastSetCannotBeDisabled() {
        var options = PasswordOptions(sets: [.digits])
        XCTAssertFalse(options.setEnabled(.digits, false))
        XCTAssertTrue(options.isEnabled(.digits))
        XCTAssertEqual(PasswordOptions(sets: []).enabledSets, [.lowercase])
    }

    func testLookAlikesAreAvoided() {
        var options = PasswordOptions(length: 64)
        options.avoidLookAlikes = true
        for _ in 0..<100 {
            let password = PasswordGenerator.generate(options)
            XCTAssertFalse(password.contains { PasswordOptions.lookAlikes.contains($0) })
        }
    }

    func testPasswordsDiffer() {
        XCTAssertNotEqual(PasswordGenerator.generate(), PasswordGenerator.generate())
    }
}

final class PasswordStrengthTests: XCTestCase {
    func testEmptyHasNoRating() {
        XCTAssertNil(PasswordStrength.rate(""))
        XCTAssertEqual(PasswordStrength.entropyBits(""), 0)
    }

    func testKnownPasswords() {
        let cases: [(String, PasswordStrength)] = [
            ("abc", .weak), ("password", .weak), ("aaaaaaaaaaaa", .weak),
            ("12345678", .weak), ("abcdefghijkl", .weak), ("Tr0ub4dor", .fair),
            ("Tr0ub4dor&3x", .good), ("correcthorsebat", .fair), ("Summer2024!x", .good),
            ("kT9#mQ2$vL7!xR4@wZ8%", .strong),
        ]
        for (password, expected) in cases {
            XCTAssertEqual(PasswordStrength.rate(password), expected, password)
        }
    }

    func testShortPasswordsAreWeak() {
        XCTAssertEqual(PasswordStrength.rate("kT9#mQ2"), .weak)
    }

    func testFixedEntropyValues() {
        let cases: [(String, Double)] = [
            ("password", 34.08), ("Tr0ub4dor", 53.59), ("kT9#mQ2$vL7!xR4@wZ8%", 131.4),
            ("abc", 7.05), ("aaaaaaaaaaaa", 17.63),
        ]
        for (password, bits) in cases {
            XCTAssertEqual(PasswordStrength.entropyBits(password), bits, accuracy: 0.01, password)
        }
    }

    func testDefaultGeneratedPasswordIsStrong() {
        for _ in 0..<50 {
            XCTAssertEqual(PasswordStrength.rate(PasswordGenerator.generate()), .strong)
        }
    }
}
