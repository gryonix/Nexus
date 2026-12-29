import XCTest
@testable import ServiceCatalog

final class OutgoingMailSettingTests: XCTestCase {
    func testTheSecretNeverLeavesTheProfileOrReachesTheEntries() throws {
        let setting = try XCTUnwrap(AppSettingRegistry.setting(key: "forgejo_smtp_password"))
        var settings = ServiceSettings()
        settings.set(setting, to: "hunter2")
        XCTAssertEqual(settings.appSettings[setting.key], AppSetting.secretMarker)
        XCTAssertTrue(settings.isSecretSet(setting))
        let encoded = String(decoding: try JSONEncoder().encode(settings), as: UTF8.self)
        XCTAssertFalse(encoded.contains("hunter2"))
        XCTAssertNil(settings.appSettingEntries[setting.key])
        settings.set(setting, to: "")
        XCTAssertFalse(settings.isSecretSet(setting))
    }

    func testMailLinesAppearOnlyWithAHost() throws {
        var settings = ServiceSettings()
        let service = try XCTUnwrap(ServiceRegistry.service(.n8n))
        func compose() throws -> String {
            let context = ServiceContext(domain: "example.com", sshUser: "admin", settings: settings)
            return try XCTUnwrap(service.composeFile(context)?.composeContents)
        }
        XCTAssertFalse(try compose().contains("N8N_SMTP"))
        settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: "n8n_smtp_host")), to: "mx.example.com")
        settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: "n8n_smtp_security")), to: "ssl")
        let mail = try compose()
        XCTAssertTrue(mail.contains("N8N_SMTP_HOST: \"mx.example.com\""))
        XCTAssertTrue(mail.contains("N8N_SMTP_SSL: \"true\""))
        XCTAssertFalse(mail.contains("N8N_SMTP_PASS"))
    }

    func testTextValidationRejectsWhatCouldBreakTheFile() {
        XCTAssertTrue(AppSetting.Validation.host.accepts("smtp.example.com"))
        XCTAssertFalse(AppSetting.Validation.host.accepts("a b"))
        XCTAssertFalse(AppSetting.Validation.line.accepts("a\"b"))
        XCTAssertFalse(AppSetting.Validation.email.accepts("a\nb"))
        XCTAssertFalse(AppSetting.Validation.line.accepts("a$b"))
        XCTAssertTrue(AppSetting.Validation.email.accepts("me@example.com"))
    }
}
