import XCTest

@testable import gryonixNexus

@MainActor
final class SettingsSearchTests: XCTestCase {
    private func found(_ query: String) -> [String] {
        SettingsSearch.entries.filter { SettingsSearch.matches(query, $0) }.map(\.title)
    }

    func testAPageIsFoundByAWordOnIt() {
        XCTAssertTrue(found("haptic").contains("Sounds and haptics"))
        XCTAssertTrue(found("opens on").contains("Server screen"))
    }

    func testCaseAndAccentsDoNotMatter() {
        XCTAssertTrue(found("APPEARANCE").contains("Appearance"))
        XCTAssertTrue(found("icloud").contains("iCloud sync"))
    }

    func testABlankQueryFindsNothing() {
        XCTAssertTrue(found("   ").isEmpty)
    }
}
