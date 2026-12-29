import Foundation
import Testing
@testable import ServerControl

@Suite struct MailProfileTests {
    private func payloads(_ kind: MailProfile.Kind) throws -> [[String: Any]] {
        let data = try #require(MailProfile.mobileconfig(address: "anna@example.net", host: "mail.example.net", kind: kind))
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(plist["PayloadType"] as? String == "Configuration")
        return try #require(plist["PayloadContent"] as? [[String: Any]])
    }

    @Test func imapCarriesBothServersAndNoPassword() throws {
        let mail = try #require(try payloads(.imap(withGroupware: false)).first)
        #expect(mail["PayloadType"] as? String == "com.apple.mail.managed")
        #expect(mail["IncomingMailServerHostName"] as? String == "mail.example.net")
        #expect(mail["IncomingMailServerPortNumber"] as? Int == 993)
        #expect(mail["OutgoingMailServerPortNumber"] as? Int == 587)
        #expect(mail["IncomingMailServerUsername"] as? String == "anna@example.net")
        #expect(mail["IncomingPassword"] == nil)
    }

    @Test func groupwareAddsCalendarsAndContacts() throws {
        let types = try payloads(.imap(withGroupware: true)).compactMap { $0["PayloadType"] as? String }
        #expect(types == ["com.apple.mail.managed", "com.apple.caldav.account", "com.apple.carddav.account"])
    }

    @Test func exchangeIsOneActiveSyncAccount() throws {
        let all = try payloads(.exchange)
        #expect(all.count == 1)
        #expect(all.first?["PayloadType"] as? String == "com.apple.eas.account")
        #expect(all.first?["Host"] as? String == "mail.example.net")
        #expect(all.first?["SSL"] as? Bool == true)
    }

    @Test func payloadIdsAreUniqueAndStable() throws {
        let first = try payloads(.imap(withGroupware: true)).compactMap { $0["PayloadUUID"] as? String }
        let again = try payloads(.imap(withGroupware: true)).compactMap { $0["PayloadUUID"] as? String }
        #expect(Set(first).count == first.count)
        #expect(first == again)
    }

    @Test func refusesABrokenAddressOrHost() {
        #expect(MailProfile.mobileconfig(address: "anna", host: "mail.example.net", kind: .exchange) == nil)
        #expect(MailProfile.mobileconfig(address: "anna@example.net", host: "", kind: .exchange) == nil)
    }
}
