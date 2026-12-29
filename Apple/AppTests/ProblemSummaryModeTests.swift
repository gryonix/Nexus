import ServerControl
import XCTest

@testable import gryonixNexus

final class ProblemSummaryModeTests: XCTestCase {
    private let all = ServerProblem.allCases
    private let counts: [ServerProblem: Int] = [.serviceDown: 1]

    func testStoredChoiceWins() {
        XCTAssertEqual(ProblemSummaryMode.resolve(raw: "never", legacyShown: true), .never)
    }

    func testOldSwitchCarriesOver() {
        XCTAssertEqual(ProblemSummaryMode.resolve(raw: "", legacyShown: true), .always)
        XCTAssertEqual(ProblemSummaryMode.resolve(raw: "", legacyShown: false), .never)
    }

    func testFreshInstallShowsOnlyProblems() {
        XCTAssertEqual(ProblemSummaryMode.resolve(raw: "", legacyShown: nil), .problems)
    }

    func testProblemsModeKeepsNonZeroAndChosenTiles() {
        XCTAssertEqual(ProblemSummaryMode.problems.tiles(enabled: all, counts: counts, selection: nil),
                       [.serviceDown])
        XCTAssertEqual(ProblemSummaryMode.problems.tiles(enabled: all, counts: counts, selection: .unreachable),
                       [.unreachable, .serviceDown])
        XCTAssertEqual(ProblemSummaryMode.problems.tiles(enabled: all, counts: [:], selection: nil), [])
    }

    func testAlwaysAndNever() {
        XCTAssertEqual(ProblemSummaryMode.always.tiles(enabled: all, counts: [:], selection: nil), all)
        XCTAssertEqual(ProblemSummaryMode.never.tiles(enabled: all, counts: counts, selection: nil), [])
    }
}
