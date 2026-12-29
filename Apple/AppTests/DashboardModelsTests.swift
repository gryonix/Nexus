import ServerControl
import ServiceCatalog
import XCTest

@testable import gryonixNexus

@MainActor
final class DashboardModelsTests: XCTestCase {
    private func fresh(_ index: Int) -> Deployment {
        let deployment = DemoServer.deployments()[index]
        DashboardModels.shared.forget(deployment.id)
        return deployment
    }

    /// A redraw with an older list copy keeps the edit
    func testARedrawKeepsTheScreensOwnChange() throws {
        let listed = fresh(0)
        let models = DashboardModels.shared
        defer { models.forget(listed.id) }
        let model = models.model(for: listed)
        let setting = try XCTUnwrap(AppSettingRegistry.setting(key: "adguard_query_log"))
        var edited = listed
        edited.serviceSettings.set(setting, to: "false")
        model.replaceDeployment(edited)

        XCTAssertTrue(models.model(for: listed) === model)
        XCTAssertEqual(model.deployment.serviceSettings.value(of: setting), "false")
    }

    func testANewCopyFromTheListIsTaken() {
        let listed = fresh(1)
        let models = DashboardModels.shared
        defer { models.forget(listed.id) }
        let model = models.model(for: listed)
        var renamed = listed
        renamed.name = "renamed elsewhere"

        _ = models.model(for: renamed)
        XCTAssertEqual(model.deployment.name, "renamed elsewhere")
    }
}
