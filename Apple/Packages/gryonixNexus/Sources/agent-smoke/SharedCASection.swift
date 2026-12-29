import AgentClient
import Crypto
import Foundation
import ServerControl

/// One certificate signed by an issuer key
@available(macOS 15.0, *)
func smokeCertificate(_ key: P256.Signing.PrivateKey, by issuer: P256.Signing.PrivateKey,
                      subject: String, names: [String]) throws -> String {
    let now = Date()
    let fields = SharedCertificate.Fields(
        serial: (0..<16).map { _ in UInt8.random(in: 1...0x7F) }, issuer: SharedCertificate.rootName,
        subject: subject, notBefore: now - 3600, notAfter: now + SharedCertificate.intermediateLifetime,
        publicKey: key.publicKey.x963Representation, issuerPublicKey: issuer.publicKey.x963Representation,
        permittedNames: names)
    let tbs = SharedCertificate.tbs(fields)
    let der = SharedCertificate.certificate(tbs: tbs, signature: try issuer.signature(for: tbs).derRepresentation)
    return SharedCertificate.pem(der)
}

/// Sets, reads and clears the shared home-sites authority
@available(macOS 15.0, *)
func sharedCASection(_ agent: AgentClient, report: Report) async throws {
    let env = ProcessInfo.processInfo.environment
    guard let domain = env["AGENT_SHARED_CA_DOMAIN"] else {
        report.note("AGENT_SHARED_CA_DOMAIN unset — the shared CA section is not exercised")
        return
    }
    if env["AGENT_SHARED_CA_CLEAR"] == "1" {
        let cleared = try await agent.setSharedCA(rootPEM: "", intermediatePEM: "", intermediateKeyPEM: "")
        report.check("SetSharedCA with an empty root clears it", cleared.rootPem.isEmpty)
        return
    }
    if let host = env["AGENT_SHARED_CA_ALIAS"] {
        let aliases = try await agent.setLocalAlias(host: host, on: true)
        report.check("SetLocalAlias gives \(host) a .local name", aliases[host] != nil, aliases[host] ?? "")
    }
    let rootKey = P256.Signing.PrivateKey()
    let interKey = P256.Signing.PrivateKey()
    let root = try smokeCertificate(rootKey, by: rootKey, subject: SharedCertificate.rootName, names: [])
    let names = SharedCertificate.permittedNames(domains: [domain])
    let inter = try smokeCertificate(interKey, by: rootKey, subject: "smoke home sites", names: names)
    do {
        _ = try await agent.setSharedCA(rootPEM: root, intermediatePEM: inter,
                                        intermediateKeyPEM: P256.Signing.PrivateKey().pemRepresentation)
        report.check("SetSharedCA with a foreign key is refused", false, "it answered instead")
    } catch {
        report.check("SetSharedCA with a foreign key is refused", rpcCode(error) == "failed_precondition",
                     "\(rpcCode(error) ?? "?"): \(rpcMessage(error))")
    }
    let set = try await agent.setSharedCA(rootPEM: root, intermediatePEM: inter, intermediateKeyPEM: interKey.pemRepresentation)
    report.check("SetSharedCA answers with the new root", set.rootPem == root)
    let read = try await agent.getSharedCA()
    report.check("GetSharedCA reads the same chain", read.rootPem == root && read.intermediatePem == inter)
    let local = try await agent.getLocalRootCA()
    report.check("GetLocalRootCA now gives the shared root", local == root)
    if let out = env["AGENT_SHARED_CA_OUT"] { try root.write(toFile: out, atomically: true, encoding: .utf8) }
    let profile = Data("<?xml version=\"1.0\"?><plist><dict/></plist>".utf8)
    let signed = try await agent.signProfile(profile)
    report.observe("SignProfile", signed.signed.isEmpty ? "unsigned (no public certificate)" : "signed by \(signed.signer)")
    if let out = env["AGENT_SHARED_CA_SIGNED_OUT"], !signed.signed.isEmpty {
        try signed.signed.write(to: URL(fileURLWithPath: out))
    }
}
