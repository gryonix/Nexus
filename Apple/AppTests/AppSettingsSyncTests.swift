import ServerControl
import ServiceCatalog
import XCTest

@testable import gryonixNexus

@MainActor
final class AppSettingsSyncTests: XCTestCase {
    private let deployment = Deployment(name: "test", topology: .singleHost, domain: "example.com",
                                        entry: HostEndpoint(host: "203.0.113.10", user: "server-user"))

    func testTheServerValueReplacesThisDevicesCopy() {
        let adopted = DashboardViewModel.adopting(["adguard_doh": "true", "adguard_query_log": "false"],
                                                  into: deployment)
        let doh = try! XCTUnwrap(AppSettingRegistry.setting(key: "adguard_doh"))
        let log = try! XCTUnwrap(AppSettingRegistry.setting(key: "adguard_query_log"))
        XCTAssertEqual(adopted.serviceSettings.value(of: doh), "true")
        XCTAssertEqual(adopted.serviceSettings.value(of: log), "false")
    }

    func testUnknownKeysAndSecretsAreIgnored() {
        let adopted = DashboardViewModel.adopting(["made_up_key": "x", "vaultwarden_smtp_password": "hunter2"],
                                                  into: deployment)
        XCTAssertEqual(adopted, deployment)
    }
}
