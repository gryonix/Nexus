import ServerControl
import ServiceCatalog
import XCTest
@testable import gryonixNexus

final class ServerSearchTests: XCTestCase {
    private let server = Deployment(name: "Orion", topology: .singleHost, domain: "example.net",
                                    entry: HostEndpoint(host: "203.0.113.9", user: "root"),
                                    services: [.vaultwarden, .immich])

    func testEmptyQueryMatchesEverything() {
        XCTAssertTrue(ServerSearch.matches(server, query: "  "))
    }

    func testNameAndAddressIgnoreCase() {
        XCTAssertTrue(ServerSearch.matches(server, query: "orion"))
        XCTAssertTrue(ServerSearch.matches(server, query: "EXAMPLE.net"))
        XCTAssertTrue(ServerSearch.matches(server, query: "203.0.113"))
    }

    func testServiceNameAndSiteAddress() {
        XCTAssertTrue(ServerSearch.matches(server, query: "vaultwarden"))
        XCTAssertTrue(ServerSearch.matches(server, query: "photos.example"))
    }

    func testUnrelatedTextDoesNotMatch() {
        XCTAssertFalse(ServerSearch.matches(server, query: "jellyfin"))
    }
}
