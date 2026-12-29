import VPNTunnel
import XCTest

@testable import gryonixNexus

final class WidgetPushTests: XCTestCase {
    func testAPushFromAnUnknownServerIsIgnored() {
        XCTAssertFalse(WidgetPush.received(["gnx": ["kind": "gnx.widgets", "server_id": "nobody"]]))
        XCTAssertFalse(WidgetPush.received(["gnx": ["kind": "gnx.alert.raid"]]))
    }
}
