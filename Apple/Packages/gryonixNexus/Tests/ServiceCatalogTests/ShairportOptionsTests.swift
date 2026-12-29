import ServiceCatalog
import XCTest

final class ShairportOptionsTests: XCTestCase {
    private func config(_ options: String, output: String = "hw:CARD=vc4hdmi0,DEV=0") -> String {
        ShairportSyncService.configContents(ServiceContext(domain: "example.com", sshUser: "admin",
                                                           settings: ServiceSettings(shairportOutput: output,
                                                                                     shairportOptions: options)))
    }

    func testOptionsBecomeAConfigAndBadValuesAreDropped() {
        let text = config("interpolation=soxr;output_rate=44100;audio_backend_latency_offset_in_seconds=-0.15;volume_range_db=500;mixer_control_name=PCM;output_format=S16\";x;session_timeout=1e3")
        XCTAssertEqual(text, "general = {\n  interpolation = \"soxr\";\n  audio_backend_latency_offset_in_seconds = -0.15;\n};\nalsa = {\n  mixer_control_name = \"PCM\";\n  output_rate = 44100;\n};\n")
        XCTAssertEqual(config(""), "general = {\n};\nalsa = {\n};\n")
    }

    private static let session = "sessioncontrol = {\n  run_this_before_entering_active_state = \"/bin/sh -c 'echo on > /run/speaker-power/airplay'\";\n  run_this_after_exiting_active_state = \"/bin/sh -c 'echo off > /run/speaker-power/airplay'\";\n  active_state_timeout = 10.0;\n};\n"

    private func power(_ options: String, output: String = "hw:CARD=T8,DEV=0") -> ShairportSyncService.SpeakerPower {
        ShairportSyncService.speakerPower(ServiceContext(domain: "example.com", sshUser: "admin",
                                                         settings: ServiceSettings(shairportOutput: output, shairportOptions: options)))
    }

    func testThePowerOptionsAreParsedLikeTheAgent() {
        XCTAssertEqual(power(""), .init(onConnect: false, offDisconnect: false, offDelay: 120))
        XCTAssertEqual(power("power_on_connect=yes;power_off_disconnect=yes;power_off_delay=300"),
                       .init(onConnect: true, offDisconnect: true, offDelay: 300))
        XCTAssertEqual(power("power_off_delay=5;power_on_connect=maybe").offDelay, 120)
        XCTAssertFalse(power("power_on_connect=maybe").onConnect)
        XCTAssertTrue(power("cec_volume=yes", output: "hw:CARD=vc4hdmi0,DEV=0").onConnect)
        XCTAssertFalse(power("cec_volume=yes;power_on_connect=no", output: "hw:CARD=vc4hdmi0,DEV=0").onConnect)
    }

    func testThePlayerReportsSessionsOnlyWhenAPowerSwitchIsOn() {
        XCTAssertEqual(config("power_on_connect=yes", output: "hw:CARD=T8,DEV=0"),
                       "general = {\n};\nalsa = {\n  buffer_size = 9600;\n  period_size = 1200;\n};\n" + Self.session)
        XCTAssertFalse(config("power_on_connect=no;power_off_disconnect=no").contains("sessioncontrol"))
        let context = ServiceContext(domain: "example.com", sshUser: "admin",
                                     settings: ServiceSettings(shairportOptions: "power_off_disconnect=yes"))
        XCTAssertTrue(ShairportSyncService().composeFile(context)!.composeContents
            .contains("- /run/gryonixnexus/speaker-power:/run/speaker-power"))
    }

    func testTheTextRoundTripsInFileOrder() {
        let text = ShairportSyncService.optionsText(["output_rate": "44100", "interpolation": "soxr", "session_timeout": ""])
        XCTAssertEqual(text, "interpolation=soxr;output_rate=44100")
        XCTAssertEqual(ShairportSyncService.parsedOptions(text).map(\.key), ["interpolation", "output_rate"])
    }

    func testTheComposeMountsTheConfig() {
        let context = ServiceContext(domain: "example.com", sshUser: "admin", settings: ServiceSettings())
        let compose = ShairportSyncService().composeFile(context)!.composeContents
        XCTAssertTrue(compose.contains("- ./shairport-sync.conf:/etc/shairport-sync.conf:ro"))
        let steps = ShairportSyncService().setupSteps(context).joined()
        XCTAssertTrue(steps.contains("cat > shairport-sync.conf <<'EOF_SHAIRPORT_CONF'\ngeneral = {\n};\nalsa = {\n};\nEOF_SHAIRPORT_CONF"))
    }

    func testHDMIVolumeForcesTheSliderOffAndSharesTheMetadataPipe() {
        let options = "cec_volume=yes;cec_volume_min=5;cec_volume_max=60"
        XCTAssertEqual(config(options), "general = {\n  ignore_volume_control = \"yes\";\n};\nalsa = {\n};\nmetadata = {\n  enabled = \"yes\";\n  include_cover_art = \"no\";\n  pipe_name = \"/run/shairport-sync/metadata\";\n  pipe_timeout = 5000;\n};\n" + Self.session)
        XCTAssertEqual(config("cec_volume=no"), "general = {\n};\nalsa = {\n};\n")
        XCTAssertEqual(config(options, output: "hw:CARD=T8,DEV=0"), "general = {\n};\nalsa = {\n  buffer_size = 9600;\n  period_size = 1200;\n};\n")
        let context = ServiceContext(domain: "example.com", sshUser: "admin",
                                     settings: ServiceSettings(shairportOutput: "hw:CARD=vc4hdmi0,DEV=0", shairportOptions: options))
        XCTAssertTrue(ShairportSyncService().composeFile(context)!.composeContents
            .contains(":/etc/shairport-sync.conf:ro\n      - /run/shairport-sync:/run/shairport-sync\n      - /run/gryonixnexus/speaker-power:/run/speaker-power\n    command:"))
        XCTAssertEqual(ShairportSyncService.cecVolume(context), .init(enabled: true, lowest: 5, highest: 60))
    }

    func testABadHDMIRangeFallsBackAndKeepsTheGap() {
        let bad = ServiceContext(domain: "example.com", sshUser: "admin",
                                 settings: ServiceSettings(shairportOptions: "cec_volume=yes;cec_volume_min=50;cec_volume_max=10"))
        XCTAssertEqual(ShairportSyncService.cecVolume(bad), .init(enabled: true, lowest: 9, highest: 10))
        let none = ServiceContext(domain: "example.com", sshUser: "admin", settings: ServiceSettings())
        XCTAssertEqual(ShairportSyncService.cecVolume(none), .init(enabled: false, lowest: 1, highest: 40))
        let wakes = ServiceContext(domain: "example.com", sshUser: "admin",
                                   settings: ServiceSettings(shairportOptions: "cec_volume=yes;cec_tv_wakes=yes"))
        XCTAssertFalse(ShairportSyncService.cecVolume(wakes).tvOff)
        XCTAssertEqual(ShairportSyncService.cecVolume(none).offDelay, 2)
        let timed = ServiceContext(domain: "example.com", sshUser: "admin", settings: ServiceSettings(
            shairportOptions: "cec_volume=yes;cec_tv_wait=30;cec_off_delay=5;cec_grace=999;cec_keep_connected=yes"))
        let custom = ShairportSyncService.cecVolume(timed)
        XCTAssertEqual([custom.tvWait, custom.offDelay, custom.grace], [30, 5, 15])
        XCTAssertFalse(custom.disconnect)
    }

    func testAPlugBufferNeverDropsBelowATenth() {
        let key = "audio_backend_buffer_desired_length_in_seconds"
        XCTAssertTrue(config("\(key)=0.03", output: "hw:CARD=T8,DEV=0").contains("  \(key) = 0.1;\n"))
        XCTAssertTrue(config("\(key)=0.3", output: "hw:CARD=T8,DEV=0").contains("= 0.3;\n"))
        XCTAssertTrue(config("\(key)=0.03", output: "default").contains("= 0.03;\n"))
    }

    func testAHardwareMixerNeverGetsAPositiveLoudestVolume() {
        let usb = "hw:CARD=T8,DEV=0"
        let positive = config("mixer_control_name=PCM;volume_max_db=24", output: usb)
        XCTAssertFalse(positive.contains("volume_max_db"), positive)
        XCTAssertTrue(positive.contains("mixer_control_name = \"PCM\";"))
        XCTAssertTrue(config("mixer_control_name=PCM;volume_max_db=-6", output: usb).contains("volume_max_db = -6;"))
    }

    func testSoftwareVolumeClampsTheLoudestVolumeToZero() {
        let usb = "hw:CARD=T8,DEV=0"
        XCTAssertTrue(config("volume_max_db=24", output: usb).contains("volume_max_db = 0;"))
        XCTAssertTrue(config("volume_max_db=-3", output: usb).contains("volume_max_db = -3;"))
        let context = ServiceContext(domain: "example.com", sshUser: "admin",
                                     settings: ServiceSettings(shairportOptions: "mixer_control_name=PCM"))
        XCTAssertEqual(ShairportSyncService.mixerControl(context), "PCM")
    }

    func testACardIsFoundByIDOrNumber() {
        XCTAssertEqual(ShairportSyncService.cardReference("plughw:CARD=T8,DEV=0"), "T8")
        XCTAssertEqual(ShairportSyncService.cardReference("hw:1,0"), "card1")
        XCTAssertNil(ShairportSyncService.cardReference("hdmi:CARD=vc4hdmi0,DEV=0"))
        XCTAssertNil(ShairportSyncService.cardReference("default"))
    }

    func testTheHubSpotifyKeysNeverContradictEachOther() {
        let hardware = ShairportSyncService.hubSpotifyOutput("hw:CARD=T8,DEV=0", mixer: "PCM", volumeController: "softvol")
        XCTAssertEqual(hardware, ["device": "plughw:CARD=T8,DEV=0", "control": "hw:CARD=T8", "mixer": "PCM", "volume_controller": "alsa"])
        let software = ShairportSyncService.hubSpotifyOutput("hw:CARD=T8,DEV=0", mixer: "", volumeController: "alsa")
        XCTAssertEqual(software, ["device": "plughw:CARD=T8,DEV=0", "control": "", "mixer": "", "volume_controller": "softvol"])
        let hdmi = ShairportSyncService.hubSpotifyOutput("hdmi:CARD=vc4hdmi0,DEV=0", mixer: "PCM", volumeController: "none")
        XCTAssertEqual(hdmi, ["device": "hdmi:CARD=vc4hdmi0,DEV=0", "control": "", "mixer": "", "volume_controller": "none"])
        XCTAssertEqual(ShairportSyncService.hubSpotifyOutput("default", mixer: "", volumeController: "")["device"], "")
        XCTAssertEqual(ShairportSyncService.hubSpotifyOutput("hw:2,0", mixer: "PCM", volumeController: "")["control"], "hw:2")
        XCTAssertEqual(ShairportSyncService.listedDevice("plughw:CARD=T8,DEV=0"), "hw:CARD=T8,DEV=0")
        XCTAssertEqual(ShairportSyncService.listedDevice(""), "default")
    }
}
