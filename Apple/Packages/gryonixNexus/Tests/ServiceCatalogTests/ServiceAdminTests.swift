import XCTest
@testable import ServiceCatalog

final class ServiceAdminTests: XCTestCase {
    static let expected: [String: String] = [
        "adguard-home": "/", "anythingllm": "/settings", "crafty-controller": "/panel/dashboard",
        "forgejo": "/-/admin", "gitlab": "/admin", "home-assistant": "/config",
        "immich": "/admin", "jellyfin": "/web/#/dashboard", "litellm": "/ui",
        "mailcow": "/admin", "mailu": "/admin", "stalwart": "/admin", "n8n": "/settings",
        "nextcloud": "/settings/admin", "open-webui": "/admin", "passbolt": "/app/administration",
        "photoprism": "/library/settings", "pihole": "/admin", "seafile": "/sys/",
        "vaultwarden": "/admin", "vpn-panel": "/",
    ]

    func testEveryAdminPathMatchesTheTable() {
        var actual: [String: String] = [:]
        for service in ServiceRegistry.all {
            if let path = service.adminPath { actual[service.id.rawValue] = path }
        }
        XCTAssertEqual(actual, Self.expected)
    }

    func testUrlJoinsSiteAndPath() {
        let site = URL(string: "https://a.example.org")
        XCTAssertEqual(ServiceAdmin.url(site: site, path: "/admin")?.absoluteString,
                       "https://a.example.org/admin")
        XCTAssertEqual(ServiceAdmin.url(site: site, path: "/web/#/dashboard")?.absoluteString,
                       "https://a.example.org/web/#/dashboard")
        XCTAssertEqual(ServiceAdmin.url(site: site, path: "/")?.absoluteString,
                       "https://a.example.org/")
    }

    func testTrailingSlashAndSitePathAreKept() {
        let slash = URL(string: "https://a.example.org/")
        XCTAssertEqual(ServiceAdmin.url(site: slash, path: "/admin")?.absoluteString,
                       "https://a.example.org/admin")
        let nested = URL(string: "https://a.example.org/sub/")
        XCTAssertEqual(ServiceAdmin.url(site: nested, path: "/sys/")?.absoluteString,
                       "https://a.example.org/sub/sys/")
    }

    func testNoPathOrNoSiteMeansNoUrl() {
        XCTAssertNil(ServiceAdmin.url(site: URL(string: "https://a.example.org"), path: nil))
        XCTAssertNil(ServiceAdmin.url(site: nil, path: "/admin"))
        XCTAssertNil(ServiceRegistry.all.first { $0.id == .headscale }?.adminPath)
        XCTAssertNil(ServiceRegistry.all.first { $0.id == .authelia }?.adminPath)
    }
}
