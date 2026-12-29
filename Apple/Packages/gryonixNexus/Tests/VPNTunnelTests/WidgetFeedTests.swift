import CryptoKit
import XCTest
@testable import VPNTunnel

final class WidgetFeedTests: XCTestCase {
    private var directory: URL!
    private let deployment = UUID()
    private let keyHex = String(repeating: "07", count: 32)

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        RelayStub.reset()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private var snapshots: FleetSnapshotStore {
        FleetSnapshotStore(fileURL: directory.appendingPathComponent("snapshot.json"))
    }

    private func feed() -> WidgetFeed {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [RelayStub.self]
        return WidgetFeed(fileURL: directory.appendingPathComponent("feed.json"), snapshots: snapshots,
                          session: URLSession(configuration: configuration))
    }

    private func configured(_ feed: WidgetFeed) {
        feed.update { config in
            config.relays = ["https://push.test"]
            config.deviceToken = "phone"
            config.deviceSecret = "secret"
            config.targets = ["srv-1": .init(deploymentID: deployment, name: "orion",
                                             machine: .init(label: "orion", isServicesMachine: true),
                                             machineLabels: [], key: keyHex)]
        }
    }

    private func summary(at: TimeInterval, services: Int) -> [String: Any] {
        ["kind": "gnx.widgets", "server_id": "srv-1", "at": at, "services": ["total": services, "attention": 0],
         "metrics": ["cpu": 12.5, "mem_used": 1, "mem_total": 4, "disk_used": 5, "disk_total": 10]]
    }

    func testASummaryFillsTheReadingsAndKeepsTheRest() {
        var server = FleetSnapshot.Server(id: UUID(), name: "orion",
                                          updates: .init(waiting: 2, checked: 5, lastRunOnServer: nil, takenAt: Date()))
        let gnx: [String: Any] = [
            "kind": "gnx.widgets",
            "services": ["total": 9, "attention": 1],
            "backups": ["on": true, "every_days": 1, "services": 3, "retention": 7],
            "metrics": ["cpu": 12.5, "mem_used": 1, "mem_total": 4, "disk_used": 5, "disk_total": 10],
        ]
        WidgetSummary.apply(gnx, at: Date(timeIntervalSince1970: 100), to: &server)
        XCTAssertEqual(server.services?.needingAttention, 1)
        XCTAssertEqual(server.backups?.everyDays, 1)
        XCTAssertEqual(server.metrics?.diskPercent, 50)
        XCTAssertNil(server.security)
        XCTAssertEqual(server.updates?.waiting, 2, "a summary without updates keeps the app's reading")
    }

    /// What the agent sends the relay to keep
    private func sealed(_ gnx: [String: Any], key: String? = nil, serverID: String = "srv-1") throws -> [String: Any] {
        let keyData = Data(repeating: key == nil ? 7 : 8, count: 32)
        let plain = try JSONSerialization.data(withJSONObject: gnx)
        let box = try ChaChaPoly.seal(plain, using: SymmetricKey(data: keyData), authenticating: Data(serverID.utf8))
        return ["server_id": serverID, "at": gnx["at"] ?? 0, "sealed": box.combined.base64EncodedString()]
    }

    func testTheRelaysSummaryReachesTheSnapshot() async throws {
        let feed = feed()
        configured(feed)
        RelayStub.answer = ["servers": [try sealed(summary(at: 1_800_000_000, services: 9))]]
        let changed = await feed.refresh(now: Date(timeIntervalSince1970: 1_800_000_100))
        XCTAssertTrue(changed)
        let server = try XCTUnwrap(snapshots.read()?.servers.first)
        XCTAssertEqual(server.id, deployment)
        XCTAssertEqual(server.services?.total, 9)
        XCTAssertEqual(RelayStub.requests.first?.url?.absoluteString, "https://push.test/v1/devices/phone/widgets")
        XCTAssertEqual(RelayStub.requests.first?.value(forHTTPHeaderField: "x-gryonix-device-secret"), "secret")
    }

    func testOnlyTheServersOwnKeyOpensTheBlob() throws {
        let targets: [String: WidgetFeedConfig.Target] = [
            "srv-1": .init(deploymentID: deployment, name: "orion", machine: .init(label: "orion", isServicesMachine: true),
                           machineLabels: [], key: keyHex),
            "srv-2": .init(deploymentID: UUID(), name: "vega", machine: .init(label: "vega", isServicesMachine: true),
                           machineLabels: [], key: keyHex),
        ]
        let good = try sealed(summary(at: 1, services: 9))
        XCTAssertEqual(WidgetFeed.open(good, targets: targets)?["server_id"] as? String, "srv-1")
        XCTAssertNil(WidgetFeed.open(try sealed(summary(at: 1, services: 9), key: "other"), targets: targets))
        var moved = good
        moved["server_id"] = "srv-2"
        XCTAssertNil(WidgetFeed.open(moved, targets: targets), "a blob moved to another server does not open")
        XCTAssertNil(WidgetFeed.open(["server_id": "srv-1", "services": ["total": 9]], targets: targets),
                     "plain readings are not taken from the relay")
    }

    /// The agent's Rust test seals the same golden blob
    func testABlobTheAgentSealedOpensHere() {
        let targets: [String: WidgetFeedConfig.Target] = [
            "srv-golden": .init(deploymentID: deployment, name: "orion",
                                machine: .init(label: "orion", isServicesMachine: true), machineLabels: [], key: keyHex),
        ]
        let item: [String: Any] = ["server_id": "srv-golden", "at": 7, "sealed": "qydxCPQIXHh2ciexuEGEIElEpFujfEeXJH9WMQPklRXRRyKY2tbrpjVLnPf/c9aMZg8zRA6Uuzd0V/oPLbqCg76onBnPjo3yJao/BLKZZXx0ym0bp4as0twmTpnipzSwskvA30srm7cESciPBxgx20I1rf4ziBo="]
        let gnx = WidgetFeed.open(item, targets: targets)
        XCTAssertEqual((gnx?["services"] as? [String: Any])?["total"] as? Int, 2)
    }

    func testAnOlderSummaryDoesNotOverwriteNewerReadings() async {
        let feed = feed()
        configured(feed)
        let targets = feed.read()!.targets
        XCTAssertTrue(feed.take(summary(at: 2_000, services: 9), targets: targets))
        XCTAssertFalse(feed.take(summary(at: 1_000, services: 3), targets: targets))
        XCTAssertFalse(feed.take(summary(at: 2_000, services: 3), targets: targets), "the same summary again")
        XCTAssertEqual(snapshots.read()?.servers.first?.services?.total, 9)
    }

    func testAServerTheAppDoesNotKnowIsSkipped() {
        let feed = feed()
        configured(feed)
        var stranger = summary(at: 1_000, services: 9)
        stranger["server_id"] = "srv-other"
        XCTAssertFalse(feed.take(stranger, targets: feed.read()!.targets))
        XCTAssertNil(snapshots.read())
    }

    func testFetchesCloseTogetherShareOneAnswer() async {
        let feed = feed()
        configured(feed)
        RelayStub.answer = ["servers": []]
        await feed.refresh(now: Date(timeIntervalSince1970: 1_000))
        await feed.refresh(now: Date(timeIntervalSince1970: 1_030))
        XCTAssertEqual(RelayStub.requests.count, 1)
        await feed.refresh(now: Date(timeIntervalSince1970: 1_000 + WidgetFeed.minimumGap + 1))
        XCTAssertEqual(RelayStub.requests.count, 2)
    }

    func testTheWidgetTokenWaitsForThePhonesOwnToken() async throws {
        let feed = feed()
        RelayStub.status = 204
        let sentEarly = await feed.registerWidgetToken("abc")
        XCTAssertFalse(sentEarly, "no phone token yet")
        XCTAssertTrue(RelayStub.requests.isEmpty)
        configured(feed)
        let sent = await feed.registerWidgetToken()
        XCTAssertTrue(sent)
        let request = try XCTUnwrap(RelayStub.requests.first)
        XCTAssertEqual(request.httpMethod, "PUT")
        XCTAssertEqual(request.url?.path, "/v1/devices/phone/widgets")
        XCTAssertEqual(feed.read()?.widgetTokenSent, true)
        let again = await feed.registerWidgetToken()
        XCTAssertFalse(again, "already sent")
        XCTAssertEqual(RelayStub.requests.count, 1)
    }
}

/// The relay, answering from memory
final class RelayStub: URLProtocol {
    nonisolated(unsafe) static var answer: [String: Any] = [:]
    nonisolated(unsafe) static var status = 200
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func reset() {
        answer = [:]
        status = 200
        requests = []
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requests.append(request)
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: (try? JSONSerialization.data(withJSONObject: Self.answer)) ?? Data())
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
