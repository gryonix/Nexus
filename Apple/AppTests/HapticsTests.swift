import SwiftUI
import XCTest

@testable import gryonixNexus

@MainActor
final class HapticsTests: XCTestCase {
    private let key = Haptics.settingKey

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: Haptics.levelKey)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: Haptics.levelKey)
        super.tearDown()
    }

    func testAnOldSwitchBecomesALevel() {
        UserDefaults.standard.set(false, forKey: key)
        XCTAssertEqual(Haptics.level, .off)
        UserDefaults.standard.set(true, forKey: key)
        XCTAssertEqual(Haptics.level, .all)
    }

    func testImportantOnlyKeepsOutcomesAndDropsTaps() {
        Haptics.level = .important
        XCTAssertTrue(Haptics.allows(.success))
        XCTAssertTrue(Haptics.allows(.weighty))
        XCTAssertFalse(Haptics.allows(.tap))
        XCTAssertFalse(Haptics.allows(.selection))
        XCTAssertTrue(UserDefaults.standard.bool(forKey: key), "the old switch still reads as on")
        Haptics.level = .off
        XCTAssertFalse(Haptics.allows(.failure))
        XCTAssertFalse(UserDefaults.standard.bool(forKey: key))
    }

    func testOnlyADestructiveButtonFeelsHeavier() {
        XCTAssertEqual(Haptics.feel(forRole: .destructive), .weighty)
        XCTAssertEqual(Haptics.feel(forRole: nil), .tap)
        XCTAssertEqual(Haptics.feel(forRole: .cancel), .tap)
    }

    func testFeedbackIsOnUntilItIsTurnedOff() {
        UserDefaults.standard.removeObject(forKey: key)
        XCTAssertTrue(Haptics.isEnabled, "a fresh install should feel its buttons")

        UserDefaults.standard.set(false, forKey: key)
        XCTAssertFalse(Haptics.isEnabled)

        UserDefaults.standard.set(true, forKey: key)
        XCTAssertTrue(Haptics.isEnabled)
    }

    /// Playing with the setting off must not reach the engine
    func testPlayingIsInertWhileTheSettingIsOff() {
        UserDefaults.standard.set(false, forKey: key)
        Haptics.play(.tap)
        Haptics.play(.weighty)
        Haptics.play(.success)
        Haptics.play(.failure)
        XCTAssertFalse(Haptics.isEnabled)
    }
}
