import XCTest
@testable import ServiceCatalog

final class StalwartServiceTests: XCTestCase {
    private let context = ServiceContext(domain: "example.com", sshUser: "admin")
    private let service = StalwartService()

    func testTheMailHostIsMailDotTheDomain() {
        XCTAssertEqual(service.requiredHostname(forDomain: "example.com"), "mail.example.com")
        XCTAssertEqual(service.webIngress(context)?.hostname, "mail.example.com")
        XCTAssertEqual(service.webIngress(context)?.upstreamPort, 8105)
    }

    func testTheAgentWritesTheComposeFileNotAScript() {
        XCTAssertNil(service.composeFile(context))
        let compose = StalwartService.composeContents(context)
        XCTAssertTrue(compose.contains("image: stalwartlabs/stalwart:v1.2.4"))
        XCTAssertTrue(compose.contains("      - \"587:587\"\n"))
        XCTAssertTrue(compose.contains("      - \"127.0.0.1:8105:8080\"\n"))
        XCTAssertTrue(compose.contains("      - /opt/stalwart/etc:/etc/stalwart\n"))
        XCTAssertTrue(compose.hasSuffix("/var/lib/stalwart\n"))
    }

    func testOnlyTheMailPortsAreOpen() {
        XCTAssertEqual(service.firewallPorts(context).map(\.port), [25, 465, 587, 993, 4190])
    }

    func testTheDkimDumpIsTheOnlyExtraPrivilege() {
        XCTAssertEqual(service.extraSudoers(context).map(\.binaryPath),
                       ["/opt/gryonixnexus-stalwart-dkim.sh"])
    }

    func testTheBackupStopsTheOneContainerAndKeepsItsDataFolder() throws {
        let backup = try XCTUnwrap(service.actions(context).backup)
        guard case .wrapperScript(let spec) = backup, case .archive(let plan) = spec.plan else {
            return XCTFail("expected an archive plan")
        }
        XCTAssertEqual(plan.quiesceServices, ["stalwart"])
        XCTAssertEqual(plan.dataPath, "/opt/stalwart")
        XCTAssertTrue(plan.encryptsByDefault)
    }

    func testTheSetupScriptNeverStopsTheOtherServices() {
        let steps = service.setupSteps(context)
        XCTAssertEqual(steps.count, 1)
        XCTAssertFalse(steps[0].contains("fail "))
        XCTAssertFalse(steps[0].contains("exit"))
    }

    func testTheReportReadsTheAdministratorFromTheSavedLogin() throws {
        let report = try XCTUnwrap(service.reportSteps(context).first)
        XCTAssertTrue(report.contains("sed -n 1p /opt/stalwart/.admin"))
        XCTAssertTrue(report.contains("sed -n 2p /opt/stalwart/.admin"))
        XCTAssertTrue(report.contains("https://mail.example.com/admin"))
    }

    func testUninstallRemovesTheDataAndTheHelpers() {
        let spec = service.uninstallSpec(context)
        XCTAssertEqual(spec.dataPaths, ["/opt/stalwart"])
        XCTAssertTrue(spec.postSteps.contains { $0.contains("gryonixnexus-stalwart-dkim.sh") })
    }
}
