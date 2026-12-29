import XCTest
@testable import ServerControl

final class PostQuantumSSHChoiceTests: XCTestCase {
    private var fileURL: URL!
    private var store: FileDeploymentStore!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("gryonixnexus-pq-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("deployments.json")
        store = FileDeploymentStore(fileURL: fileURL)
    }

    override func tearDown() {
        SSHQuantumChoices.adopt([])
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        super.tearDown()
    }

    private func server(host: String, quantum: Bool?) -> Deployment {
        var deployment = Deployment(name: host, topology: .singleHost, entry: HostEndpoint(host: host, user: "admin"))
        deployment.postQuantumSSH = quantum
        return deployment
    }

    func testAServerWithNoChoiceIsOn() {
        XCTAssertTrue(server(host: "a.example", quantum: nil).isPostQuantumSSHOn)
        XCTAssertFalse(server(host: "a.example", quantum: false).isPostQuantumSSHOn)
    }

    func testTheChoiceSurvivesASaveAndALoad() throws {
        try store.save([server(host: "a.example", quantum: false), server(host: "b.example", quantum: true)])
        XCTAssertEqual(try store.load().map(\.postQuantumSSH), [false, true])
    }

    func testAnOlderFileWithoutTheKeyLoadsAsOn() throws {
        let old = try DeploymentListCodec.encode([server(host: "a.example", quantum: nil)])
        let text = try XCTUnwrap(String(data: old, encoding: .utf8))
        XCTAssertFalse(text.contains("postQuantumSSH"))
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try old.write(to: fileURL)
        XCTAssertTrue(try store.load().allSatisfy(\.isPostQuantumSSHOn))
    }

    func testLoadingAndSavingTheListSetsTheOptOutPerHost() throws {
        try store.save([server(host: "Off.Example", quantum: false), server(host: "on.example", quantum: nil)])
        XCTAssertFalse(SSHQuantumChoices.isEnabled(forHost: "off.example"))
        XCTAssertTrue(SSHQuantumChoices.isEnabled(forHost: "on.example"))
        try store.save([server(host: "off.example", quantum: true)])
        XCTAssertTrue(SSHQuantumChoices.isEnabled(forHost: "off.example"))
        SSHQuantumChoices.setEnabled(false, forHosts: ["x"])
        _ = try store.load()
        XCTAssertTrue(SSHQuantumChoices.isEnabled(forHost: "x"), "a load follows the saved list")
    }

    func testEveryAddressTheAppDialsIsCovered() {
        var deployment = server(host: "relay.example", quantum: false)
        deployment.homeWGAddress = "10.8.0.2"
        XCTAssertTrue(Set(deployment.sshHostNames).isSuperset(of: ["relay.example", "10.8.0.2"]))
    }
}
