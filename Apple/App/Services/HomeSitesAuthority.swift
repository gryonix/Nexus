import CryptoKit
import Foundation
import Security
import ServerControl

/// The home-sites root; its key stays on this device
struct HomeSitesAuthority {
    struct Root: Codable, Equatable {
        let certificatePEM: String
        let key: Data
    }

    struct Intermediate {
        let certificatePEM: String
        let keyPEM: String
    }

    private static let service = "com.skaymer.gryonixnexus.homesites"
    private static let account = "root"

    /// The stored root, made on first use
    static func root() throws -> Root {
        if let data = load(), let root = try? JSONDecoder().decode(Root.self, from: data) { return root }
        let root = try makeRoot()
        try save(JSONEncoder().encode(root))
        return root
    }

    /// The stored root, never made here
    static func existingRoot() -> Root? {
        load().flatMap { try? JSONDecoder().decode(Root.self, from: $0) }
    }

    private static func makeRoot(now: Date = Date()) throws -> Root {
        let key = P256.Signing.PrivateKey()
        let point = key.publicKey.x963Representation
        let fields = SharedCertificate.Fields(
            serial: randomSerial(), issuer: SharedCertificate.rootName, subject: SharedCertificate.rootName,
            notBefore: now - 3600, notAfter: now + SharedCertificate.rootLifetime,
            publicKey: point, issuerPublicKey: point, permittedNames: [])
        let der = try signed(fields, with: key)
        return Root(certificatePEM: SharedCertificate.pem(der), key: key.rawRepresentation)
    }

    /// A fresh intermediate for one server and its domains
    static func intermediate(for serverName: String, domains: [String], root: Root,
                             now: Date = Date()) throws -> Intermediate {
        let rootKey = try P256.Signing.PrivateKey(rawRepresentation: root.key)
        let key = P256.Signing.PrivateKey()
        let fields = SharedCertificate.Fields(
            serial: randomSerial(), issuer: SharedCertificate.rootName,
            subject: "\(serverName) home sites", notBefore: now - 3600,
            notAfter: now + SharedCertificate.intermediateLifetime,
            publicKey: key.publicKey.x963Representation, issuerPublicKey: rootKey.publicKey.x963Representation,
            permittedNames: SharedCertificate.permittedNames(domains: domains))
        let der = try signed(fields, with: rootKey)
        return Intermediate(certificatePEM: SharedCertificate.pem(der), keyPEM: key.pemRepresentation)
    }

    /// Whether the server's intermediate still serves these domains
    static func isCurrent(_ intermediatePEM: String, domains: [String], now: Date = Date()) -> Bool {
        guard let summary = SharedCertificate.summary(pem: intermediatePEM) else { return false }
        let wanted = Set(SharedCertificate.permittedNames(domains: domains))
        return summary.notAfter.timeIntervalSince(now) > SharedCertificate.renewalMargin
            && Set(summary.permittedNames) == wanted
    }

    private static func signed(_ fields: SharedCertificate.Fields, with key: P256.Signing.PrivateKey) throws -> Data {
        let tbs = SharedCertificate.tbs(fields)
        return SharedCertificate.certificate(tbs: tbs, signature: try key.signature(for: tbs).derRepresentation)
    }

    private static func randomSerial() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        bytes[0] &= 0x7F
        bytes[0] |= 0x01
        return bytes
    }

    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: kCFBooleanTrue as Any,
            kSecUseDataProtectionKeychain as String: true,
        ]
    }

    private static func load() -> Data? {
        #if DEBUG
        if MemoryKeychain.isArmed { return MemoryKeychain.shared.data(service: service, account: account) }
        #endif
        var ask = query
        ask[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(ask as CFDictionary, &item) == errSecSuccess else { return nil }
        return item as? Data
    }

    private static func save(_ data: Data) throws {
        #if DEBUG
        if MemoryKeychain.isArmed {
            MemoryKeychain.shared.set(data, service: service, account: account)
            return
        }
        #endif
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainStore.KeychainError.unexpectedStatus(status) }
    }
}
