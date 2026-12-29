import CryptoKit
import Foundation

/// Stable profile ids from a digest
enum ProfileIdentity {
    static func uuid(from digest: String, salt: String) -> String {
        let hash = SHA256.hash(data: Data((digest + salt).utf8)).map { String(format: "%02X", $0) }.joined()
        let h = Array(hash)
        let parts = [h[0..<8], h[8..<12], h[12..<16], h[16..<20], h[20..<32]].map { String($0) }
        return parts.joined(separator: "-")
    }

    static func digest(of text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// A profile sending this device's DNS to DoH
public enum DohProfile {
    public static func mobileconfig(url: String, serverName: String) -> Data? {
        guard let parsed = URL(string: url), parsed.scheme == "https", parsed.host != nil else { return nil }
        let digest = ProfileIdentity.digest(of: url)
        let suffix = String(digest.prefix(12))
        let name = "\(serverName) DNS"
        let payload: [String: Any] = [
            "PayloadType": "com.apple.dnsSettings.managed",
            "PayloadVersion": 1,
            "PayloadIdentifier": "app.gryonixnexus.doh.\(suffix).dns",
            "PayloadUUID": ProfileIdentity.uuid(from: digest, salt: "dns"),
            "PayloadDisplayName": name,
            "DNSSettings": ["DNSProtocol": "HTTPS", "ServerURL": url],
        ]
        let profile: [String: Any] = [
            "PayloadType": "Configuration",
            "PayloadVersion": 1,
            "PayloadIdentifier": "app.gryonixnexus.doh.\(suffix)",
            "PayloadUUID": ProfileIdentity.uuid(from: digest, salt: "profile"),
            "PayloadScope": "System",
            "PayloadDisplayName": name,
            "PayloadContent": [payload],
        ]
        return try? PropertyListSerialization.data(fromPropertyList: profile, format: .xml, options: 0)
    }
}
