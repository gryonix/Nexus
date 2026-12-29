import XCTest
@testable import ServiceCatalog

final class EnvOnlySettingTests: XCTestCase {
    private func compose(_ id: ServiceID, _ pairs: [(String, String)] = []) throws -> String {
        var settings = ServiceSettings()
        for (key, value) in pairs {
            settings.set(try XCTUnwrap(AppSettingRegistry.setting(key: key)), to: value)
        }
        let context = ServiceContext(domain: "example.com", sshUser: "admin", settings: settings)
        return try XCTUnwrap(ServiceRegistry.service(id)?.composeFile(context)?.composeContents)
    }

    func testDefaultsKeepTheTimeZoneAndAddNoLines() throws {
        let text = try compose(.n8n)
        XCTAssertTrue(text.contains("GENERIC_TIMEZONE: UTC"))
        for marker in ["EXECUTIONS_DATA", "N8N_DEFAULT_LOCALE"] { XCTAssertFalse(text.contains(marker)) }
        XCTAssertFalse(try compose(.ollama).contains("OLLAMA_KEEP_ALIVE"))
    }

    func testChangedValuesBecomeEnvironmentLines() throws {
        let ollama = try compose(.ollama, [("ollama_keep_alive", "-1"), ("ollama_flash_attention", "true")])
        XCTAssertTrue(ollama.contains("OLLAMA_KEEP_ALIVE: \"-1\"\n      OLLAMA_FLASH_ATTENTION: \"1\""))
        let n8n = try compose(.n8n, [("n8n_timezone", "Europe/Berlin"), ("n8n_prune_executions", "false")])
        XCTAssertTrue(n8n.contains("GENERIC_TIMEZONE: Europe/Berlin\n      EXECUTIONS_DATA_PRUNE: \"false\""))
        XCTAssertTrue(try compose(.passbolt, [("passbolt_registration_public", "true")])
            .contains("PASSBOLT_REGISTRATION_PUBLIC: \"true\""))
        XCTAssertTrue(try compose(.photoprism, [("photoprism_readonly", "true")])
            .contains("PHOTOPRISM_READONLY: \"true\""))
    }

    func testAPublishedAddressReplacesTheHostName() throws {
        let text = try compose(.jellyfin, [("jellyfin_published_url", "http://10.0.0.5:8096")])
        XCTAssertTrue(text.contains("JELLYFIN_PublishedServerUrl: \"http://10.0.0.5:8096\""))
    }
}
