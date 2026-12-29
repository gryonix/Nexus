import XCTest

@testable import gryonixNexus

@MainActor
final class BarStyleSettingTests: XCTestCase {
    private func settings(_ name: String) -> (TabBarSettings, UserDefaults) {
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        return (TabBarSettings(defaults: store), store)
    }

    func testAFreshInstallStartsOnAppleBarsEverywhere() {
        let (tabs, store) = settings("bar.fresh")
        XCTAssertEqual(tabs.groupStripStyle, .system)
        XCTAssertEqual(store.string(forKey: "tabs.barStyle"), "system", "the start must be written down")
    }

    func testAnExistingInstallWithAnUnwrittenKeyKeepsThisAppsOwnBar() {
        let name = "bar.default"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        store.set(true, forKey: "welcome.shown")
        XCTAssertEqual(TabBarSettings(defaults: store).groupStripStyle, .custom)
    }

    func testAServersSectionsStartWithTextBelowAsTheBarAtTheBottom() {
        let (tabs, store) = settings("bar.labels")
        XCTAssertEqual(tabs.sectionLabels, .below)
        XCTAssertEqual(SectionLabels.allCases.count, 4)
        tabs.sectionLabels = .beside
        XCTAssertEqual(TabBarSettings(defaults: store).sectionLabels, .beside)
    }

    func testAChoiceOfSystemSurvivesARestart() {
        let name = "bar.persist"
        let (first, store) = settings(name)
        first.groupStripStyle = .system

        let second = TabBarSettings(defaults: store)
        XCTAssertEqual(second.groupStripStyle, .system,
                       "the setting must round-trip — a picked system strip cannot revert to custom")
    }

    func testAnUnrecognisedStoredValueFallsBackToCustom() {
        let name = "bar.garbage"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        store.set("liquid-glass-deluxe", forKey: "tabs.barStyle")
        XCTAssertEqual(TabBarSettings(defaults: store).groupStripStyle, .custom)
    }
}
