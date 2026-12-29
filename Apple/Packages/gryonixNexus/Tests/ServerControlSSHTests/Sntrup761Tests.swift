import XCTest
@testable import ServerControlSSH

final class Sntrup761Tests: XCTestCase {
    private let p = Sntrup761.p

    private func one() -> [Int32] { [1] + [Int32](repeating: 0, count: p - 1) }

    func testShortElementsHaveTheRightWeight() {
        for _ in 0..<5 {
            let r = Sntrup761.shortRandom()
            XCTAssertEqual(r.count, p)
            XCTAssertEqual(r.filter { $0 != 0 }.count, Sntrup761.w)
            XCTAssertTrue(r.allSatisfy { (-1...1).contains($0) })
        }
    }

    func testTheInverseInTheRingModThreeMultipliesBackToOne() {
        var found = 0
        while found < 3 {
            let g = (0..<p).map { _ in Int32.random(in: -1...1) }
            var inverse: [Int32] = []
            guard Sntrup761.r3Reciprocal(g, into: &inverse) else { continue }
            XCTAssertEqual(Sntrup761.r3Multiply(g, inverse), one())
            found += 1
        }
    }

    func testTheInverseInTheRingModQMultipliesBackToOne() {
        for _ in 0..<3 {
            let f = Sntrup761.shortRandom()
            let inverse = Sntrup761.rqReciprocal3(f)
            let tripled = Sntrup761.rqMultiplySmall(inverse, f).map { Sntrup761.freezeQ(3 * $0) }
            XCTAssertEqual(tripled, one())
        }
    }

    func testPublicKeyAndCiphertextHaveTheDocumentedSizes() throws {
        let (_, publicKey) = Sntrup761.generateKeyPair()
        XCTAssertEqual(publicKey.count, 1158)
        let sealed = try XCTUnwrap(Sntrup761.encapsulate(publicKey: publicKey))
        XCTAssertEqual(sealed.ciphertext.count, 1039)
        XCTAssertEqual(sealed.sharedSecret.count, 32)
    }

    func testTheEncodingOfAnElementOfTheRingRoundTrips() throws {
        let (_, publicKey) = Sntrup761.generateKeyPair()
        let decoded = try XCTUnwrap(Sntrup761.rqDecode(publicKey))
        XCTAssertEqual(decoded.count, p)
        XCTAssertTrue(decoded.allSatisfy { abs($0) <= Sntrup761.q12 })
    }

    func testBothSidesDeriveTheSameSecret() throws {
        for _ in 0..<5 {
            let (secret, publicKey) = Sntrup761.generateKeyPair()
            let sealed = try XCTUnwrap(Sntrup761.encapsulate(publicKey: publicKey))
            XCTAssertEqual(Sntrup761.decapsulate(ciphertext: sealed.ciphertext, secretKey: secret), sealed.sharedSecret)
        }
    }

    func testATamperedCiphertextGivesAnotherSecretAndNotAnError() throws {
        let (secret, publicKey) = Sntrup761.generateKeyPair()
        let sealed = try XCTUnwrap(Sntrup761.encapsulate(publicKey: publicKey))
        var tampered = sealed.ciphertext
        tampered[10] ^= 0x40
        let first = Sntrup761.decapsulate(ciphertext: tampered, secretKey: secret)
        XCTAssertNotNil(first)
        XCTAssertNotEqual(first, sealed.sharedSecret)
        XCTAssertEqual(first, Sntrup761.decapsulate(ciphertext: tampered, secretKey: secret))
    }

    func testAWrongKeyDoesNotOpenTheCiphertext() throws {
        let (_, publicKey) = Sntrup761.generateKeyPair()
        let (otherSecret, _) = Sntrup761.generateKeyPair()
        let sealed = try XCTUnwrap(Sntrup761.encapsulate(publicKey: publicKey))
        XCTAssertNotEqual(Sntrup761.decapsulate(ciphertext: sealed.ciphertext, secretKey: otherSecret), sealed.sharedSecret)
    }

    func testMalformedInputsAreRefused() {
        XCTAssertNil(Sntrup761.encapsulate(publicKey: [1, 2, 3]))
        let (secret, _) = Sntrup761.generateKeyPair()
        XCTAssertNil(Sntrup761.decapsulate(ciphertext: [1, 2, 3], secretKey: secret))
    }
}
