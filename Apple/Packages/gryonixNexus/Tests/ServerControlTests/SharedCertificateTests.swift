import CryptoKit
import Foundation
@testable import ServerControl
import XCTest

final class SharedCertificateTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_796_428_800)

    private func issue(_ key: P256.Signing.PrivateKey, by issuer: P256.Signing.PrivateKey,
                       subject: String, names: [String]) throws -> Data {
        let fields = SharedCertificate.Fields(
            serial: Array(repeating: 0x5A, count: 16), issuer: SharedCertificate.rootName, subject: subject,
            notBefore: start, notAfter: start + SharedCertificate.intermediateLifetime,
            publicKey: key.publicKey.x963Representation, issuerPublicKey: issuer.publicKey.x963Representation,
            permittedNames: names)
        let tbs = SharedCertificate.tbs(fields)
        let signature = try issuer.signature(for: tbs).derRepresentation
        return SharedCertificate.certificate(tbs: tbs, signature: signature)
    }

    private func openssl(_ args: [String]) throws -> (Bool, String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["openssl"] + args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()
        let text = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (process.terminationStatus == 0, text)
    }

    func testOpenSSLTakesTheChainAndHoldsTheIntermediateToItsNames() throws {
        let rootKey = P256.Signing.PrivateKey()
        let interKey = P256.Signing.PrivateKey()
        let root = try issue(rootKey, by: rootKey, subject: SharedCertificate.rootName, names: [])
        let names = SharedCertificate.permittedNames(domains: ["Home.Example.net", "", "local"])
        XCTAssertEqual(names, ["local", "home.example.net"])
        let inter = try issue(interKey, by: rootKey, subject: "orion home sites", names: names)

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let path = { dir.appendingPathComponent($0).path }
        try SharedCertificate.pem(root).write(toFile: path("root.crt"), atomically: true, encoding: .utf8)
        try SharedCertificate.pem(inter).write(toFile: path("inter.crt"), atomically: true, encoding: .utf8)
        try interKey.pemRepresentation.write(toFile: path("inter.key"), atomically: true, encoding: .utf8)
        guard (try? openssl(["version"]))?.0 == true else { throw XCTSkip("no openssl here") }

        let chain = try openssl(["verify", "-x509_strict", "-CAfile", path("root.crt"), path("inter.crt")])
        XCTAssertTrue(chain.0, chain.1)
        for (host, allowed) in [("vault.local", true), ("cloud.home.example.net", true), ("www.google.com", false)] {
            _ = try openssl(["req", "-new", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:P-256", "-nodes",
                             "-keyout", path("leaf.key"), "-subj", "/", "-addext", "subjectAltName=DNS:\(host)",
                             "-out", path("leaf.csr")])
            _ = try openssl(["x509", "-req", "-in", path("leaf.csr"), "-CA", path("inter.crt"), "-CAkey", path("inter.key"),
                             "-days", "1", "-copy_extensions", "copy", "-out", path("leaf.crt")])
            let verdict = try openssl(["verify", "-CAfile", path("root.crt"), "-untrusted", path("inter.crt"), path("leaf.crt")])
            XCTAssertEqual(verdict.0, allowed, "\(host): \(verdict.1)")
        }
    }

    func testTheSummaryReadsBackWhatWasWritten() throws {
        let rootKey = P256.Signing.PrivateKey()
        let interKey = P256.Signing.PrivateKey()
        let inter = try issue(interKey, by: rootKey, subject: "orion home sites", names: ["local", "example.org"])
        let summary = try XCTUnwrap(SharedCertificate.summary(pem: SharedCertificate.pem(inter)))
        XCTAssertEqual(summary.permittedNames, ["local", "example.org"])
        XCTAssertEqual(summary.notAfter, start + SharedCertificate.intermediateLifetime)
        XCTAssertEqual(summary.publicKey, interKey.publicKey.x963Representation)
    }

    /// The same bytes the Kotlin builder is held to
    func testTheSignedPartIsPinned() {
        let point = Data([0x04] + Array(repeating: 0x11, count: 32) + Array(repeating: 0x22, count: 32))
        let issuerPoint = Data([0x04] + Array(repeating: 0x33, count: 32) + Array(repeating: 0x44, count: 32))
        let fields = SharedCertificate.Fields(
            serial: [0x80, 0x01], issuer: SharedCertificate.rootName, subject: "orion home sites",
            notBefore: start, notAfter: Date(timeIntervalSince1970: 2_556_144_000),
            publicKey: point, issuerPublicKey: issuerPoint, permittedNames: ["local", "example.org"])
        let hex = SharedCertificate.tbs(fields).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(hex, Self.pinnedTBS)
    }

    static let pinnedTBS = "3082015fa0030201020203008001300a06082a8648ce3d040302301b3119301706035504030c104e6578757320486f6d652053697465733020170d3236313230353030303030305a180f32303531303130313030303030305a301b3119301706035504030c106f72696f6e20686f6d652073697465733059301306072a8648ce3d020106082a8648ce3d0301070342000411111111111111111111111111111111111111111111111111111111111111112222222222222222222222222222222222222222222222222222222222222222a3818f30818c30120603551d130101ff040830060101ff020100300e0603551d0f0101ff040403020106301d0603551d0e04160414be7332b866f216f8c4a956bb8c9e687d37330ecd301f0603551d23041830168014cbfafeb24b4be1ea3c8661c50f3619a200e1f1f730260603551d1e0101ff041c301aa018300782056c6f63616c300d820b6578616d706c652e6f7267"
}
