import XCTest
@testable import ServiceCatalog

final class AppSettingTests: XCTestCase {
    private func context(_ settings: ServiceSettings = ServiceSettings()) -> ServiceContext {
        ServiceContext(domain: "example.com", sshUser: "admin", settings: settings)
    }

    func testEveryDefaultIsAnAllowedValueAndKeysAreUnique() {
        let all = AppSettingRegistry.all
        XCTAssertEqual(Set(all.map(\.key)).count, all.count)
        for setting in all where setting.allowedValues.isEmpty == false {
            XCTAssertTrue(setting.allowedValues.contains(setting.defaultValue), setting.key)
        }
    }

    func testUntouchedSettingsLeaveNoTraceInGeneratedFiles() throws {
        for id in [ServiceID.vaultwarden, .forgejo, .nextcloud, .pihole] {
            let compose = try XCTUnwrap(ServiceRegistry.service(id)?.composeFile(context())?.composeContents)
            for setting in AppSettingRegistry.settings(for: id) {
                for marker in ["INVITATIONS_ALLOWED", "REQUIRE_SIGNIN_VIEW", "PHP_UPLOAD_LIMIT", "PHP_MEMORY_LIMIT",
                               "FTLCONF_dns_dnssec", "FTLCONF_misc_privacylevel", "FTLCONF_dns_queryLogging"] {
                    XCTAssertFalse(compose.contains(marker), "\(setting.key): \(marker)")
                }
            }
        }
    }

    func testGameAndAccessSettingsWriteOnlyTheirChangedEnvLines() throws {
        var settings = ServiceSettings()
        settings.appSettings["minecraft_java_pvp"] = "false"
        settings.appSettings["minecraft_java_difficulty"] = "easy"
        let java = try XCTUnwrap(ServiceRegistry.service(.minecraftJava)?.composeFile(context(settings))?.composeContents)
        XCTAssertTrue(java.contains("      PVP: \"false\""))
        XCTAssertFalse(java.contains("DIFFICULTY"))
        settings.appSettings["vaultwarden_org_creation"] = "none"
        let vault = try XCTUnwrap(ServiceRegistry.service(.vaultwarden)?.composeFile(context(settings))?.composeContents)
        XCTAssertTrue(vault.contains("      ORG_CREATION_USERS: \"none\"\n      ADMIN_TOKEN"))
    }

    func testNameAndHostListValidationRejectUnsafeText() {
        XCTAssertTrue(AppSetting.Validation.name.accepts("Our Server: Fun!"))
        XCTAssertFalse(AppSetting.Validation.name.accepts("a\"b"))
        XCTAssertFalse(AppSetting.Validation.name.accepts(String(repeating: "x", count: 60)))
        XCTAssertTrue(AppSetting.Validation.hostList.accepts("a.com,b.org"))
        XCTAssertFalse(AppSetting.Validation.hostList.accepts("a.com b.org"))
    }

    func testWritingTheDefaultOutExplicitlyChangesNothing() throws {
        for setting in AppSettingRegistry.all {
            var settings = ServiceSettings()
            settings.set(setting, to: setting.defaultValue)
            let service = try XCTUnwrap(ServiceRegistry.service(setting.service))
            XCTAssertEqual(service.composeFile(context(settings))?.composeContents,
                           service.composeFile(context())?.composeContents, setting.key)
        }
    }

    func testOpenWebUIRegistrationUsesItsTypedFieldAndRoleAndZoneShowInTheFiles() throws {
        var settings = ServiceSettings()
        settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: "open_webui_allow_signups")), to: "true")
        XCTAssertTrue(settings.openWebUIAllowSignups)
        XCTAssertTrue(settings.appSettings.isEmpty)
        settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: "open_webui_default_role")), to: "user")
        let chat = try XCTUnwrap(ServiceRegistry.service(.openWebUI)?.composeFile(context(settings))?.composeContents)
        XCTAssertTrue(chat.contains("ENABLE_SIGNUP: \"true\"\n      DEFAULT_USER_ROLE: \"user\""))
        settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: "crafty_timezone")), to: "Asia/Tokyo")
        let crafty = try XCTUnwrap(ServiceRegistry.service(.craftyController)?.composeFile(context(settings))?.composeContents)
        XCTAssertTrue(crafty.contains("TZ: \"Asia/Tokyo\""))
        XCTAssertFalse(try XCTUnwrap(ServiceRegistry.service(.openWebUI)?.composeFile(context())?.composeContents)
            .contains("DEFAULT_USER_ROLE"))
    }

    func testRuntimeSettingsApplyLiveAndTheZoneNeedsARestart() throws {
        for key in ["open_webui_allow_signups", "open_webui_default_role", "gitlab_open_registration"] {
            let setting = try XCTUnwrap(AppSettingRegistry.setting(key: key))
            XCTAssertFalse(setting.needsRestart, key)
            XCTAssertEqual(setting.group, .access, key)
        }
        let zone = try XCTUnwrap(AppSettingRegistry.setting(key: "crafty_timezone"))
        XCTAssertTrue(zone.needsRestart)
        XCTAssertEqual(zone.defaultValue, "Etc/UTC")
    }

    func testLiveSettingsNeedNoRestartAndLeaveTheComposeAlone() throws {
        let live = AppSettingRegistry.runtime
        XCTAssertFalse(live.isEmpty)
        for setting in live {
            XCTAssertFalse(setting.needsRestart, setting.key)
            XCTAssertNotNil(AppSettingRegistry.setting(key: setting.key), setting.key)
        }
        XCTAssertEqual(Set(live.filter { $0.group == .mail }.map(\.service)), [.nextcloud])
    }

    func testThePhoneRegionAcceptsOnlyTwoCapitalLetters() {
        XCTAssertTrue(AppSetting.Validation.region.accepts(""))
        XCTAssertTrue(AppSetting.Validation.region.accepts("DE"))
        XCTAssertFalse(AppSetting.Validation.region.accepts("de"))
        XCTAssertFalse(AppSetting.Validation.region.accepts("D"))
        XCTAssertFalse(AppSetting.Validation.region.accepts("DEU"))
    }

    func testTheLegacyRegistrationFlagStaysInItsTypedField() throws {
        let setting = try XCTUnwrap(AppSettingRegistry.setting(key: "vaultwarden_allow_signups"))
        var settings = ServiceSettings()
        settings.set(setting, to: "true")
        XCTAssertTrue(settings.vaultwardenAllowSignups)
        XCTAssertTrue(settings.appSettings.isEmpty)
        XCTAssertEqual(settings.value(of: setting), "true")
    }

    func testAnOldStoredProfileWithoutTheFieldStillDecodes() throws {
        let data = Data(#"{"vaultwardenAllowSignups":true}"#.utf8)
        let settings = try JSONDecoder().decode(ServiceSettings.self, from: data)
        XCTAssertTrue(settings.vaultwardenAllowSignups)
        XCTAssertTrue(settings.appSettings.isEmpty)
    }

    func testStoredSettingsSurviveAnEncodeDecodeRound() throws {
        var settings = ServiceSettings()
        settings.appSettings["nextcloud_upload_limit"] = "4G"
        let back = try JSONDecoder().decode(ServiceSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(back.appSettings["nextcloud_upload_limit"], "4G")
    }

    func testAdoptingCopiesOnlyTheNamedServicesSettings() {
        var edited = ServiceSettings()
        edited.appSettings["nextcloud_upload_limit"] = "4G"
        edited.appSettings["forgejo_require_signin"] = "true"
        let merged = ServiceSettings().adopting(edited, for: [.nextcloud])
        XCTAssertEqual(merged.value(forKey: "nextcloud_upload_limit"), "4G")
        XCTAssertEqual(merged.value(forKey: "forgejo_require_signin"), "false")
    }

    func testOnlyTheDangerousValueAsksForConfirmation() throws {
        let setting = try XCTUnwrap(AppSettingRegistry.setting(key: "forgejo_open_registration"))
        XCTAssertNotNil(setting.needsConfirmation(for: "true"))
        XCTAssertNil(setting.needsConfirmation(for: "false"))
    }

    func testPiholeSettingsEmitTheirFTLLinesOnlyWhenChanged() throws {
        var settings = ServiceSettings()
        settings.appSettings["pihole_dnssec"] = "true"
        settings.appSettings["pihole_privacy_level"] = "2"
        settings.appSettings["pihole_query_logging"] = "false"
        let compose = try XCTUnwrap(ServiceRegistry.service(.pihole)?.composeFile(context(settings))?.composeContents)
        XCTAssertTrue(compose.contains("FTLCONF_dns_dnssec: \"true\""))
        XCTAssertTrue(compose.contains("FTLCONF_misc_privacylevel: \"2\""))
        XCTAssertTrue(compose.contains("FTLCONF_dns_queryLogging: \"false\""))
    }
}
