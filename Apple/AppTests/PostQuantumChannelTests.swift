import ServiceCatalog
import XCTest
@testable import gryonixNexus

final class PostQuantumChannelTests: XCTestCase {
    func testAServerWithoutServicesListsNothing() {
        XCTAssertTrue(PostQuantumView.Channel.channels(for: []).isEmpty)
    }

    func testEachServiceAddsItsOwnChannel() {
        let rows = PostQuantumView.Channel.channels(for: [.wireguardVPN, .xrayReality])
        XCTAssertEqual(rows.map(\.id), ["https", "wireguard", "reality"])
    }

    func testTheMeshAppearsForHeadscaleAndForTailscale() {
        XCTAssertTrue(PostQuantumView.Channel.channels(for: [.headscale]).contains { $0.id == "mesh" })
        XCTAssertTrue(PostQuantumView.Channel.channels(for: [.tailscaleNode]).contains { $0.id == "mesh" })
    }

    func testRealityIsProtectedOnlyWhileItsSwitchIsOn() {
        let off = PostQuantumView.Channel.channels(for: [.xrayReality], realityOn: false)
        let on = PostQuantumView.Channel.channels(for: [.xrayReality], realityOn: true)
        XCTAssertEqual(off.first(where: { $0.id == "reality" })?.isProtected, false)
        XCTAssertEqual(on.first(where: { $0.id == "reality" })?.isProtected, true)
    }

    func testOnlyRealityAndTheMeshAreClassical() {
        let all: Set<ServiceID> = [.wireguardVPN, .amneziaWG, .shadowsocks, .openVPN, .xrayReality, .headscale]
        let classical = PostQuantumView.Channel.channels(for: all).filter { !$0.isProtected }.map(\.id)
        XCTAssertEqual(classical, ["reality", "mesh"])
    }
}
