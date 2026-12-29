import Foundation

/// Apple profiles that add one mailbox to a device
public enum MailProfile {
    public enum Kind: Sendable {
        /// IMAP and SMTP, plus calendars and contacts when offered
        case imap(withGroupware: Bool)
        /// Exchange ActiveSync: mail, calendars and contacts in one
        case exchange
    }

    public static func mobileconfig(address: String, host: String, kind: Kind) -> Data? {
        guard address.contains("@"), !host.isEmpty, !host.contains("/") else { return nil }
        let digest = ProfileIdentity.digest(of: "\(address)|\(host)|\(tag(kind))")
        let suffix = String(digest.prefix(12))
        let payloads = content(address: address, host: host, kind: kind).enumerated().map { index, payload in
            payload.merging([
                "PayloadVersion": 1,
                "PayloadIdentifier": "app.gryonixnexus.mail.\(suffix).\(index)",
                "PayloadUUID": ProfileIdentity.uuid(from: digest, salt: "payload\(index)"),
                "PayloadDisplayName": address,
            ]) { own, _ in own }
        }
        let profile: [String: Any] = [
            "PayloadType": "Configuration",
            "PayloadVersion": 1,
            "PayloadIdentifier": "app.gryonixnexus.mail.\(suffix)",
            "PayloadUUID": ProfileIdentity.uuid(from: digest, salt: "profile"),
            "PayloadDisplayName": address,
            "PayloadContent": payloads,
        ]
        return try? PropertyListSerialization.data(fromPropertyList: profile, format: .xml, options: 0)
    }

    /// The profile's file name
    public static func fileName(address: String, kind: Kind) -> String {
        let safe = address.map { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" ? $0 : "-" }
        return String(safe) + (tag(kind) == "eas" ? "-exchange" : "") + ".mobileconfig"
    }

    private static func tag(_ kind: Kind) -> String {
        switch kind {
        case .imap(let groupware): return groupware ? "imap+dav" : "imap"
        case .exchange: return "eas"
        }
    }

    private static func content(address: String, host: String, kind: Kind) -> [[String: Any]] {
        switch kind {
        case .exchange:
            return [exchange(address: address, host: host)]
        case .imap(let groupware):
            let mail = imap(address: address, host: host)
            return groupware ? [mail] + davAccounts(address: address, host: host) : [mail]
        }
    }

    private static func imap(address: String, host: String) -> [String: Any] {
        [
            "PayloadType": "com.apple.mail.managed",
            "EmailAccountDescription": address,
            "EmailAccountType": "EmailTypeIMAP",
            "EmailAddress": address,
            "IncomingMailServerAuthentication": "EmailAuthPassword",
            "IncomingMailServerHostName": host,
            "IncomingMailServerPortNumber": 993,
            "IncomingMailServerUseSSL": true,
            "IncomingMailServerUsername": address,
            "OutgoingMailServerAuthentication": "EmailAuthPassword",
            "OutgoingMailServerHostName": host,
            "OutgoingMailServerPortNumber": 587,
            "OutgoingMailServerUseSSL": true,
            "OutgoingMailServerUsername": address,
            "OutgoingPasswordSameAsIncomingPassword": true,
        ]
    }

    private static func davAccounts(address: String, host: String) -> [[String: Any]] {
        let principal = "/SOGo/dav/\(address)/"
        return [
            [
                "PayloadType": "com.apple.caldav.account",
                "CalDAVAccountDescription": address,
                "CalDAVHostName": host,
                "CalDAVPort": 443,
                "CalDAVPrincipalURL": principal,
                "CalDAVUseSSL": true,
                "CalDAVUsername": address,
            ],
            [
                "PayloadType": "com.apple.carddav.account",
                "CardDAVAccountDescription": address,
                "CardDAVHostName": host,
                "CardDAVPort": 443,
                "CardDAVPrincipalURL": principal,
                "CardDAVUseSSL": true,
                "CardDAVUsername": address,
            ],
        ]
    }

    private static func exchange(address: String, host: String) -> [String: Any] {
        [
            "PayloadType": "com.apple.eas.account",
            "EmailAddress": address,
            "Host": host,
            "SSL": true,
            "UserName": address,
            "MailNumberOfPastDaysToSync": 0,
        ]
    }
}
