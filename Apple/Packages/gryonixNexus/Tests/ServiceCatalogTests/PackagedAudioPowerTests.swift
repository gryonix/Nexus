import ServiceCatalog
import XCTest

final class PackagedAudioPowerTests: XCTestCase {
    private func power(_ options: String) -> ShairportSyncService.SpeakerPower {
        PackagedAudioService.speakerPower(ServiceSettings(powerOptions: options))
    }

    func testThePlayersParseTheOptionsLikeTheAgent() {
        XCTAssertEqual(power(""), .init(onConnect: false, offDisconnect: false, offDelay: 120))
        XCTAssertEqual(power("power_on_connect=yes;power_off_disconnect=yes;power_off_delay=600"),
                       .init(onConnect: true, offDisconnect: true, offDelay: 600))
        XCTAssertEqual(power("power_off_delay=5;power_on_connect=maybe").offDelay, 120)
        XCTAssertFalse(power("power_on_connect=maybe").onConnect)
    }

    func testTheOptionsAreAdoptedByTheirPlayers() {
        let settings = ServiceSettings(powerOptions: "power_off_disconnect=yes")
        let adopted = ServiceSettings().adopting(settings, for: [.raspotify])
        XCTAssertEqual(adopted.powerOptions, "power_off_disconnect=yes")
        XCTAssertEqual(ServiceSettings().adopting(settings, for: [.nextcloud]).powerOptions, "")
    }

    func testOnlyThePlayersOfTheSpeakerPowerIt() {
        XCTAssertTrue(PackagedAudioService.powering.isSuperset(of: [.raspotify, .snapclient, .upmpdcli, .bluealsa, .odio]))
        XCTAssertFalse(PackagedAudioService.powering.contains(.snapserver))
    }
}
