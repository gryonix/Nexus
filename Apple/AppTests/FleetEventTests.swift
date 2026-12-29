import ServerControl
import XCTest
@testable import gryonixNexus

@MainActor
final class FleetEventTests: XCTestCase {
    private let id = UUID()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testFirstSightOnlySetsTheBaseline() {
        let (events, baseline) = FleetEventDetector.changes(
            from: [:], to: [ServerHealthFacts(id: id, unreachable: true)], names: [id: "Orion"], at: now)
        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(baseline[id], [.unreachable])
    }

    func testStartAndClearAreReported() {
        let (started, next) = FleetEventDetector.changes(
            from: [id: []], to: [ServerHealthFacts(id: id, servicesDown: 2)], names: [id: "Orion"], at: now)
        XCTAssertEqual(started.map(\.kind), [.problemStarted])
        XCTAssertEqual(started.first?.serverProblem, .serviceDown)
        XCTAssertEqual(started.first?.server, "Orion")
        let (cleared, _) = FleetEventDetector.changes(
            from: next, to: [ServerHealthFacts(id: id, servicesDown: 0)], names: [:], at: now)
        XCTAssertEqual(cleared.map(\.kind), [.problemCleared])
    }

    func testPruneDropsOldAndKeepsNewestFirst() {
        let old = FleetEvent(date: now.addingTimeInterval(-31 * 86_400), kind: .notification, server: "")
        let earlier = FleetEvent(date: now.addingTimeInterval(-60), kind: .notification, server: "")
        let latest = FleetEvent(date: now, kind: .notification, server: "")
        XCTAssertEqual(FleetEventDetector.pruned([old, earlier, latest], now: now), [latest, earlier])
        XCTAssertEqual(FleetEventDetector.pruned([earlier, latest], now: now, cap: 1), [latest])
    }

    func testLogSurvivesReloadAndCountsUnseen() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("events-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let log = FleetEventLog(file: file)
        log.observe([ServerHealthFacts(id: id)], names: [:], now: now)
        log.observe([ServerHealthFacts(id: id, unreachable: true)], names: [:], now: now)
        log.recordNotification(id: "n1", title: "Backup failed", body: "", serverID: nil, server: "", date: now)
        log.recordNotification(id: "n1", title: "Backup failed", body: "", serverID: nil, server: "", date: now)
        XCTAssertEqual(log.events.count, 2)
        XCTAssertEqual(log.unseenCount, 2)
        log.markSeen(now: now)
        let reloaded = FleetEventLog(file: file)
        XCTAssertEqual(reloaded.events.count, 2)
        XCTAssertEqual(reloaded.unseenCount, 0)
        reloaded.observe([ServerHealthFacts(id: id, unreachable: true)], names: [:], now: now)
        XCTAssertEqual(reloaded.events.count, 2)
    }
}
