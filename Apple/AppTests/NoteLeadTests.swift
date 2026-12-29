import XCTest

@testable import gryonixNexus

final class NoteLeadTests: XCTestCase {
    func testTheFirstSentenceLeads() {
        let parts = NoteLead.split("One thing. Then the rest. And more.")
        XCTAssertEqual(parts.lead, "One thing.")
        XCTAssertEqual(parts.rest, "Then the rest. And more.")
    }

    func testASingleSentenceHasNoRest() {
        XCTAssertEqual(NoteLead.split("Needs 1.2.3 or later.").rest, "")
    }

    func testAWrittenNoteIsLookedUpInTheCatalog() {
        let key = "CPU, memory and disk can be shown together — they share one 0–100 % axis. Anything else is plotted on its own."
        XCTAssertFalse(NoteLead.split(UIL10n.string(key)).lead.isEmpty)
    }
}
