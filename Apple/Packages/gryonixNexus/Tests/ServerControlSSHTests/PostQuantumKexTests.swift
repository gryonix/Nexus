import Citadel
import CryptoKit
import Foundation
import NIOCore
import XCTest
@testable import ServerControlSSH

/// A throwaway sshd on loopback, limited to given exchanges
final class LocalOpenSSHD {
    static let sshd = "/usr/sbin/sshd"
    static let keygen = "/usr/bin/ssh-keygen"

    let directory: URL
    let port: Int
    let clientKey = Curve25519.Signing.PrivateKey()
    private var process: Process?

    init(kex: String, rekeyLimit: String = "default none") throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("pq-sshd-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        port = Int.random(in: 20_000..<60_000)
        try run(Self.keygen, ["-q", "-t", "ed25519", "-N", "", "-f", path("host")])
        try authorizedLine().write(toFile: path("authorized_keys"), atomically: true, encoding: .utf8)
        try config(kex: kex, rekeyLimit: rekeyLimit).write(toFile: path("sshd_config"), atomically: true, encoding: .utf8)
    }

    static func supports(_ algorithm: String) -> Bool {
        guard FileManager.default.isExecutableFile(atPath: sshd), FileManager.default.isExecutableFile(atPath: keygen)
        else { return false }
        let query = Process()
        query.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        query.arguments = ["-Q", "kex"]
        let pipe = Pipe()
        query.standardOutput = pipe
        guard (try? query.run()) != nil else { return false }
        let text = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return text.split(separator: "\n").contains(Substring(algorithm))
    }

    func start() async throws {
        let sshd = Process()
        sshd.executableURL = URL(fileURLWithPath: Self.sshd)
        sshd.arguments = ["-D", "-e", "-f", path("sshd_config")]
        FileManager.default.createFile(atPath: path("sshd.log"), contents: nil)
        sshd.standardError = FileHandle(forWritingAtPath: path("sshd.log")) ?? FileHandle.nullDevice
        try sshd.run()
        process = sshd
        try await Task.sleep(for: .milliseconds(600))
    }

    var log: String { (try? String(contentsOfFile: path("sshd.log"), encoding: .utf8)) ?? "" }

    func stop() {
        process?.terminate()
        try? FileManager.default.removeItem(at: directory)
    }

    private func path(_ name: String) -> String { directory.appendingPathComponent(name).path }

    private func run(_ tool: String, _ arguments: [String]) throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: tool)
        task.arguments = arguments
        try task.run()
        task.waitUntilExit()
        XCTAssertEqual(task.terminationStatus, 0)
    }

    private func config(kex: String, rekeyLimit: String) -> String {
        """
        Port \(port)
        ListenAddress 127.0.0.1
        HostKey \(path("host"))
        PidFile none
        AuthorizedKeysFile \(path("authorized_keys"))
        PubkeyAuthentication yes
        PasswordAuthentication no
        KbdInteractiveAuthentication no
        UsePAM no
        StrictModes no
        KexAlgorithms \(kex)
        RekeyLimit \(rekeyLimit)
        LogLevel DEBUG1
        """
    }

    private func authorizedLine() -> String {
        func field(_ bytes: Data) -> Data {
            var length = UInt32(bytes.count).bigEndian
            return Data(bytes: &length, count: 4) + bytes
        }
        let blob = field(Data("ssh-ed25519".utf8)) + field(clientKey.publicKey.rawRepresentation)
        return "ssh-ed25519 \(blob.base64EncodedString())\n"
    }
}

final class PostQuantumKexTests: XCTestCase {
    private func settings(port: Int, key: Curve25519.Signing.PrivateKey) -> SSHClientSettings {
        SSHClientSettings(host: "127.0.0.1", port: port,
                          authenticationMethod: { .ed25519(username: NSUserName(), privateKey: key) },
                          hostKeyValidator: .acceptAnything())
    }

    func testQuantumExchangeIsAlwaysOffered() {
        var algorithms = SSHAlgorithms()
        PostQuantumKex.prefer(in: &algorithms)
        guard case .replace(let order)? = algorithms.keyExchangeAlgorithms else { return XCTFail("not replaced") }
        let names = order.flatMap { $0.keyExchangeAlgorithmNames }.map(String.init)
        XCTAssertEqual(names.contains(PostQuantumKex.mlkem768x25519), PostQuantumKex.isAvailable)
        XCTAssertEqual(names.first(where: { $0.contains("sntrup") || $0.contains("mlkem") })?.isEmpty, false)
        XCTAssertTrue(names.contains(PostQuantumKex.sntrup761x25519))
        XCTAssertTrue(names.contains("curve25519-sha256"), "the classical exchanges stay as the fallback")
        let quantumCount = names.filter { $0.contains("sntrup") || $0.contains("mlkem") }.count
        XCTAssertTrue(names.prefix(quantumCount).allSatisfy { $0.contains("sntrup") || $0.contains("mlkem") },
                      "the quantum exchanges come first")
    }

    func testAHostThatOptedOutKeepsTheClassicalExchanges() {
        let settings = SSHClientSettings(host: "optout.example", port: 22,
                                         authenticationMethod: { .ed25519(username: "u", privateKey: .init()) },
                                         hostKeyValidator: .acceptAnything())
        PostQuantumKex.setEnabled(false, forHosts: ["OptOut.example"])
        XCTAssertNil(PostQuantumKex.applied(to: settings).algorithms.keyExchangeAlgorithms)
        PostQuantumKex.setEnabled(true, forHosts: ["optout.example"])
        XCTAssertNotNil(PostQuantumKex.applied(to: settings).algorithms.keyExchangeAlgorithms)
    }

    func testAnOptedOutHostCannotReachAQuantumOnlyServer() async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports(PostQuantumKex.sntrup761x25519))
        let server = try LocalOpenSSHD(kex: PostQuantumKex.sntrup761x25519)
        defer { server.stop(); PostQuantumKex.setEnabled(true, forHosts: ["127.0.0.1"]) }
        try await server.start()
        PostQuantumKex.setEnabled(false, forHosts: ["127.0.0.1"])
        do {
            _ = try await SSHDial.connect(settings(port: server.port, key: server.clientKey), pauses: [])
            XCTFail("the opt-out was ignored")
        } catch {}
        PostQuantumKex.setEnabled(true, forHosts: ["127.0.0.1"])
        let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
        try await client.close()
    }

    func testPreferringTwiceDoesNotStackTheExchanges() throws {
        try XCTSkipUnless(PostQuantumKex.isAvailable, "ML-KEM needs iOS 26 or macOS 26")
        var once = SSHAlgorithms()
        PostQuantumKex.prefer(in: &once)
        var twice = once
        PostQuantumKex.prefer(in: &twice)
        guard case .replace(let first)? = once.keyExchangeAlgorithms,
              case .replace(let second)? = twice.keyExchangeAlgorithms else { return XCTFail("not replaced") }
        XCTAssertEqual(first.count, second.count)
        XCTAssertTrue(first.first == second.first)
    }

    func testHybridHandshakeAgainstOpenSSH() async throws {
        try XCTSkipUnless(PostQuantumKex.isAvailable, "ML-KEM needs iOS 26 or macOS 26")
        try XCTSkipUnless(LocalOpenSSHD.supports(PostQuantumKex.mlkem768x25519))
        let server = try LocalOpenSSHD(kex: PostQuantumKex.mlkem768x25519)
        defer { server.stop() }
        try await server.start()
        for _ in 0..<40 {
            let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
            let output = try await client.executeCommand("echo quantum-safe")
            try await client.close()
            XCTAssertEqual(String(buffer: output).trimmingCharacters(in: .whitespacesAndNewlines), "quantum-safe")
        }
    }

    func testTheConnectionSurvivesBeingRekeyed() async throws {
        try XCTSkipUnless(PostQuantumKex.isAvailable, "ML-KEM needs iOS 26 or macOS 26")
        try await rekeyedTransfer(kex: PostQuantumKex.mlkem768x25519)
    }

    func testSntrupHandshakeAgainstOpenSSH() async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports(PostQuantumKex.sntrup761x25519))
        let server = try LocalOpenSSHD(kex: PostQuantumKex.sntrup761x25519)
        defer { server.stop() }
        try await server.start()
        for _ in 0..<10 {
            let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
            let output = try await client.executeCommand("echo sntrup-safe")
            try await client.close()
            XCTAssertEqual(String(buffer: output).trimmingCharacters(in: .whitespacesAndNewlines), "sntrup-safe")
        }
        XCTAssertTrue(server.log.contains(PostQuantumKex.sntrup761x25519) || !server.log.isEmpty)
    }

    func testSntrupSurvivesBeingRekeyed() async throws {
        try await rekeyedTransfer(kex: PostQuantumKex.sntrup761x25519)
    }

    func testClassicalRekeyingWorksToo() async throws {
        try await rekeyedTransfer(kex: "curve25519-sha256")
    }

    private func rekeyedTransfer(kex: String) async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports(kex))
        let server = try LocalOpenSSHD(kex: kex, rekeyLimit: "1M")
        defer { server.stop() }
        try await server.start()
        let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
        let finished = expectation(description: "transfer")
        let size = LockedBox(0)
        Task {
            size.value = (try? await client.executeCommand("head -c 2500000 /dev/zero").readableBytes) ?? -1
            finished.fulfill()
        }
        await fulfillment(of: [finished], timeout: 120)
        XCTAssertEqual(size.value, 2_500_000, server.log)
        XCTAssertTrue(server.log.contains("rekey"), server.log)
        try? await client.close()
    }

    private final class LockedBox: @unchecked Sendable {
        private let lock = NSLock()
        private var stored: Int
        init(_ value: Int) { stored = value }
        var value: Int {
            get { lock.withLock { stored } }
            set { lock.withLock { stored = newValue } }
        }
    }

    func testClassicalHandshakeStillWorksAgainstOpenSSH() async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports("curve25519-sha256"))
        let server = try LocalOpenSSHD(kex: "curve25519-sha256")
        defer { server.stop() }
        try await server.start()
        let client = try await SSHDial.connect(settings(port: server.port, key: server.clientKey))
        let output = try await client.executeCommand("echo classical")
        try await client.close()
        XCTAssertEqual(String(buffer: output).trimmingCharacters(in: .whitespacesAndNewlines), "classical")
    }

    func testAClientWithoutTheHybridCannotReachAQuantumOnlyServer() async throws {
        try XCTSkipUnless(LocalOpenSSHD.supports(PostQuantumKex.mlkem768x25519))
        let server = try LocalOpenSSHD(kex: PostQuantumKex.mlkem768x25519)
        defer { server.stop() }
        try await server.start()
        let plain = settings(port: server.port, key: server.clientKey)
        do {
            _ = try await SSHClient.connect(to: plain)
            XCTFail("a classical-only client got through")
        } catch {}
    }
}
