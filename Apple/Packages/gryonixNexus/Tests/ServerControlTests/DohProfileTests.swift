import Foundation
import ServerControl
import XCTest

final class DohProfileTests: XCTestCase {
    private let address = "https://dns.example.net/dns-query/abc123"

    private func payload(_ data: Data) throws -> [String: Any] {
        let root = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let content = try XCTUnwrap(root["PayloadContent"] as? [[String: Any]])
        return try XCTUnwrap(content.first)
    }

    func testTheProfileSendsDNSOverHTTPSToTheAddress() throws {
        let data = try XCTUnwrap(DohProfile.mobileconfig(url: address, serverName: "orion"))
        let dns = try payload(data)
        XCTAssertEqual(dns["PayloadType"] as? String, "com.apple.dnsSettings.managed")
        let settings = try XCTUnwrap(dns["DNSSettings"] as? [String: String])
        XCTAssertEqual(settings, ["DNSProtocol": "HTTPS", "ServerURL": address])
    }

    func testTheProfileInstallsForTheWholeMac() throws {
        let data = try XCTUnwrap(DohProfile.mobileconfig(url: address, serverName: "orion"))
        let root = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(root["PayloadScope"] as? String, "System")
    }

    func testTheSameAddressGivesTheSameProfileIds() throws {
        let first = try payload(XCTUnwrap(DohProfile.mobileconfig(url: address, serverName: "orion")))
        let again = try payload(XCTUnwrap(DohProfile.mobileconfig(url: address, serverName: "orion")))
        XCTAssertEqual(first["PayloadUUID"] as? String, again["PayloadUUID"] as? String)
    }

    func testOnlyAnHTTPSAddressMakesAProfile() {
        XCTAssertNil(DohProfile.mobileconfig(url: "http://dns.example.net/dns-query/x", serverName: "orion"))
        XCTAssertNil(DohProfile.mobileconfig(url: "", serverName: "orion"))
    }
}
