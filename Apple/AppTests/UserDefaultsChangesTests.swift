import XCTest
@testable import gryonixNexus

final class UserDefaultsChangesTests: XCTestCase {
    func testOnlyADifferentValueIsWritten() throws {
        let name = "UserDefaultsChangesTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var writes = 0
        let observer = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: defaults, queue: nil) { _ in writes += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }

        defaults.setIfChanged(nil, forKey: "list")
        XCTAssertEqual(writes, 0)
        defaults.setIfChanged(["a", "b"], forKey: "list")
        defaults.setIfChanged(["a", "b"], forKey: "list")
        XCTAssertEqual(writes, 1)
        defaults.setIfChanged(["b"], forKey: "list")
        XCTAssertEqual(defaults.stringArray(forKey: "list"), ["b"])
        defaults.setIfChanged(nil, forKey: "list")
        XCTAssertNil(defaults.object(forKey: "list"))
        XCTAssertEqual(writes, 3)
    }
}
