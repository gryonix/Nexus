import XCTest
@testable import ServiceCatalog

final class CompanionAppTests: XCTestCase {
    private typealias Row = (id: String, name: String, store: String, scheme: String?, package: String)

    private let expected: [Row] = [
        ("nextcloud", "Nextcloud", "1125420102", "nc", "com.nextcloud.client"),
        ("vaultwarden", "Bitwarden", "1137397744", "bitwarden", "com.x8bit.bitwarden"),
        ("immich", "Immich", "1613945652", nil, "app.alextran.immich"),
        ("jellyfin", "Jellyfin", "1480192618", nil, "org.jellyfin.mobile"),
        ("home-assistant", "Home Assistant", "1099568401", "homeassistant",
         "io.homeassistant.companion.android"),
        ("seafile", "Seafile", "639202512", nil, "com.seafile.seadroid2"),
        ("passbolt", "Passbolt", "1569629432", nil, "com.passbolt.mobile.android"),
        ("psono", "Psono", "1545581224", nil, "com.psono.psono"),
        ("minecraft-bedrock", "Minecraft", "479516143", nil, "com.mojang.minecraftpe"),
        ("odio", "Spotify", "324684580", "spotify", "com.spotify.music"),
        ("tailscale-node", "Tailscale", "1470499037", nil, "com.tailscale.ipn"),
        ("headscale", "Tailscale", "1470499037", nil, "com.tailscale.ipn"),
        ("wireguard-vpn", "WireGuard", "1441195209", nil, "com.wireguard.android"),
        ("amnezia-wg", "AmneziaVPN", "1600529900", nil, "org.amnezia.vpn"),
        ("openvpn", "OpenVPN Connect", "590379981", nil, "net.openvpn.openvpn"),
        ("xray-reality", "gryonixVPN", "", "gryonixvpn", "com.skaymer.gryonixvpn"),
        ("shadowsocks", "gryonixVPN", "", "gryonixvpn", "com.skaymer.gryonixvpn"),
        ("anythingllm", "AnythingLLM", "", nil, "com.anythingllm"),
    ]

    private var actual: [Row] {
        ServiceRegistry.all.compactMap { service in
            guard let app = service.companionApps.first else { return nil }
            return (service.id.rawValue, app.name, app.appStoreID ?? "",
                    app.iosURLScheme, app.androidPackage ?? "")
        }
    }

    func testEveryServiceWithAnAppHasExactlyTheExpectedValues() {
        let table = actual.sorted { $0.id < $1.id }
        let wanted = expected.sorted { $0.id < $1.id }
        XCTAssertEqual(table.count, wanted.count)
        for (got, want) in zip(table, wanted) {
            XCTAssertEqual(got.id, want.id)
            XCTAssertEqual(got.name, want.name, want.id)
            XCTAssertEqual(got.store, want.store, want.id)
            XCTAssertEqual(got.scheme, want.scheme, want.id)
            XCTAssertEqual(got.package, want.package, want.id)
        }
    }

    func testStoreIDsAreDigitsAndPackagesLookLikePackages() {
        for service in ServiceRegistry.all {
            for app in service.companionApps {
                if let id = app.appStoreID {
                    XCTAssertFalse(id.isEmpty)
                    XCTAssertTrue(id.allSatisfy(\.isNumber), service.id.rawValue)
                }
                if let package = app.androidPackage {
                    let parts = package.split(separator: ".", omittingEmptySubsequences: false)
                    XCTAssertGreaterThanOrEqual(parts.count, 2, package)
                    XCTAssertTrue(parts.allSatisfy { part in
                        part.first?.isLetter == true
                            && part.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
                    }, package)
                }
                if let scheme = app.iosURLScheme {
                    XCTAssertFalse(scheme.contains(":"), scheme)
                }
            }
        }
    }

    func testTheInstalledAppWinsOverTheStoreAndTheStoreOverTheWebsite() {
        let app = CompanionApp(name: "X", appStoreID: "42", iosURLScheme: "xapp", androidPackage: nil)
        let web = URL(string: "https://example.org")
        XCTAssertEqual(CompanionLauncher.iosTarget(app: app, canOpen: { _ in true }, web: web),
                       .app(URL(string: "xapp://")!))
        XCTAssertEqual(CompanionLauncher.iosTarget(app: app, canOpen: { _ in false }, web: web),
                       .store(URL(string: "itms-apps://apps.apple.com/app/id42")!))
        let noStore = CompanionApp(name: "X", appStoreID: nil, iosURLScheme: "xapp", androidPackage: nil)
        XCTAssertEqual(CompanionLauncher.iosTarget(app: noStore, canOpen: { _ in false }, web: web),
                       .web(web!))
    }

    func testNoAppAndNoWebsiteMeansNoButton() {
        XCTAssertNil(CompanionLauncher.iosTarget(app: nil, canOpen: { _ in true }, web: nil))
        XCTAssertNil(CompanionLauncher.macTarget(app: nil, web: nil))
    }

    func testTheMacOpensTheStorePageOrTheWebsite() {
        let app = CompanionApp(name: "X", appStoreID: "42")
        XCTAssertEqual(CompanionLauncher.macTarget(app: app, web: nil),
                       .store(URL(string: "https://apps.apple.com/app/id42")!))
        let web = URL(string: "https://example.org")!
        XCTAssertEqual(CompanionLauncher.macTarget(app: nil, web: web), .web(web))
    }

    func testServicesWithoutAppsHaveNone() {
        XCTAssertTrue(ServiceRegistry.all.filter { $0.id == .searxng }.allSatisfy { $0.companionApps.isEmpty })
    }

    func testOpenClawOpensItsWebsiteOnly() throws {
        let service = try XCTUnwrap(ServiceRegistry.all.first { $0.id == .openclaw })
        XCTAssertTrue(service.companionApps.isEmpty)
        let context = ServiceContext(domain: "example.com", sshUser: "admin")
        let host = try XCTUnwrap(service.webIngress(context)).hostname
        let web = try XCTUnwrap(URL(string: "https://\(host)"))
        XCTAssertEqual(CompanionLauncher.iosTarget(app: nil, canOpen: { _ in true }, web: web), .web(web))
    }
}
