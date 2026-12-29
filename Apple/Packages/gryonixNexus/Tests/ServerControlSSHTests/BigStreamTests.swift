import Citadel
import CryptoKit
import Foundation
import XCTest
@testable import ServerControlSSH

/// Large replies must come through whole, with or without rekeying
final class BigStreamTests: XCTestCase {
    private func settings(port: Int, key: Curve25519.Signing.PrivateKey) -> SSHClientSettings {
        SSHClientSettings(host: "127.0.0.1", port: port,
                          authenticationMethod: { .ed25519(username: NSUserName(), privateKey: key) },
                          hostKeyValidator: .acceptAnything())
    }

    private func transfer(bytes: Int, kex: String, rekeyLimit: String) async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports(kex))
        let server = try LocalOpenSSHD(kex: kex, rekeyLimit: rekeyLimit)
        defer { server.stop() }
        try await server.start()
        let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
        let finished = expectation(description: "transfer")
        let size = LockedCounter()
        Task {
            size.value = (try? await client.executeCommand("head -c \(bytes) /dev/zero").readableBytes) ?? -1
            finished.fulfill()
        }
        await fulfillment(of: [finished], timeout: 60)
        XCTAssertEqual(size.value, bytes, server.log)
        try? await client.close()
    }

    func testFourMegabytesClassical() async throws {
        try await transfer(bytes: 4_000_000, kex: "curve25519-sha256", rekeyLimit: "default none")
    }

    func testFourMegabytesWithSmallRekeyLimit() async throws {
        try await transfer(bytes: 4_000_000, kex: "curve25519-sha256", rekeyLimit: "64K")
    }

    func testTwentyMegabytesWithManyRekeys() async throws {
        try await transfer(bytes: 20_000_000, kex: "curve25519-sha256", rekeyLimit: "1M")
    }

    func testEightMegabytesQuantum() async throws {
        try await transfer(bytes: 8_000_000, kex: PostQuantumKex.sntrup761x25519, rekeyLimit: "3M")
    }

    private final class LockedCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var stored = 0
        var value: Int {
            get { lock.withLock { stored } }
            set { lock.withLock { stored = newValue } }
        }
    }
}
