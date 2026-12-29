import XCTest
@testable import VPNTunnel

final class FleetSnapshotMachinesTests: XCTestCase {
    private func reading(_ cpu: Double, _ label: String) -> FleetSnapshot.Reading {
        .init(cpuPercent: cpu, memUsedBytes: 1, memTotalBytes: 2, diskUsedBytes: 1,
              diskTotalBytes: 2, machineLabel: label, takenAt: Date())
    }

    func testRelayKeepsBothMachinesApart() {
        var server = FleetSnapshot.Server(id: UUID(), name: "example.com")
        server.expectMachines(["VPS", "Local"])
        server.record(reading(10, "VPS"), isServicesMachine: false)
        server.record(reading(79, "Local"), isServicesMachine: true)

        XCTAssertEqual(server.machines?.map(\.label), ["VPS", "Local"])
        XCTAssertEqual(server.machines?.map { $0.reading?.cpuPercent }, [10, 79])
        XCTAssertEqual(server.metrics?.cpuPercent, 79)
    }

    func testMachineWithoutReadingStillListed() {
        var server = FleetSnapshot.Server(id: UUID(), name: "example.com")
        server.expectMachines(["VPS", "Local"])
        server.record(reading(40, "Local"), isServicesMachine: true)
        server.expectMachines(["VPS", "Local"])

        XCTAssertNil(server.machines?.first?.reading)
        XCTAssertEqual(server.machines?.last?.reading?.cpuPercent, 40)
    }

    func testOneMachineServerHasNoList() {
        var server = FleetSnapshot.Server(id: UUID(), name: "attic.local")
        server.expectMachines(["attic"])
        server.record(reading(43, "attic"), isServicesMachine: false)

        XCTAssertNil(server.machines)
        XCTAssertEqual(server.metrics?.cpuPercent, 43)
    }

    func testOldSnapshotWithoutMachinesDecodes() throws {
        let json = #"{"id":"\#(UUID().uuidString)","name":"a","protocols":[]}"#
        let server = try JSONDecoder().decode(FleetSnapshot.Server.self, from: Data(json.utf8))
        XCTAssertNil(server.machines)
    }
}
