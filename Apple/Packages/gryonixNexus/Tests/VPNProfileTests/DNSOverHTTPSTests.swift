import Foundation
import VPNProfile
import XCTest

final class DNSOverHTTPSTests: XCTestCase {
    func testADeviceNameBecomesAClientID() {
        XCTAssertEqual(DoHClientID.from("Danila's MacBook Pro"), "danila-s-macbook-pro")
        XCTAssertEqual(DoHClientID.from("  iPhone  "), "iphone")
        XCTAssertEqual(DoHClientID.from("Мак Марины"), "mak-mariny")
        XCTAssertNil(DoHClientID.from("—"))
        XCTAssertEqual(DoHClientID.from(String(repeating: "a", count: 80))?.count, 63)
    }

    func testTheClientIDGoesAfterTheSecret() {
        XCTAssertEqual(DoHClientID.url("https://dns.example.com/dns-query/abc", device: "My Mac"),
                       "https://dns.example.com/dns-query/abc/my-mac")
        XCTAssertEqual(DoHClientID.url("https://dns.example.com/dns-query/abc", device: "?"),
                       "https://dns.example.com/dns-query/abc")
    }

    func testTCPMessagesAreSplitOnlyWhenComplete() {
        let first = Data([1, 2, 3])
        let second = Data([4, 5])
        var buffer = DNSStreamFraming.frame(first) + DNSStreamFraming.frame(second).prefix(3)
        XCTAssertEqual(DNSStreamFraming.split(&buffer), [first])
        buffer.append(5)
        XCTAssertEqual(DNSStreamFraming.split(&buffer), [second])
        XCTAssertTrue(buffer.isEmpty)
    }
}
