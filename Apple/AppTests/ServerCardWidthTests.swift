import ServerControl
import SwiftUI
import XCTest

@testable import gryonixNexus

@MainActor
final class ServerCardWidthTests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        await DemoFleetState.shared.forgetEverything()
    }

    private static let innerWidths: [CGFloat] = [320, 375, 390].map { $0 - 32 - 28 }

    private func sample(_ deployment: Deployment) -> ServerHostMetricsState {
        ServerHostMetricsState(snapshot: DemoHostMetrics.snapshot(
            deploymentID: deployment.id, host: .vps, tick: 720))
    }

    func testNoIndicatorStyleMakesACardWiderThanItsRow() {
        for deployment in DemoServer.deployments() {
            for style in MetricsIndicatorStyle.allCases {
                var styled = deployment
                styled.metricsIndicatorStyle = style
                let card = ServerMetricsCard(deployment: styled, host: .vps,
                                             state: sample(deployment))
                for inner in Self.innerWidths {
                    let demanded = width(of: card, proposing: inner)
                    XCTAssertLessThanOrEqual(
                        demanded, inner + 0.5,
                        "\(deployment.name) / \(style.rawValue) at \(inner)pt wants \(demanded)pt")
                }
            }
        }
    }

    func testTheTwoMachineCardFitsToo() {
        let deployment = DemoServer.relayPair()
        for style in MetricsIndicatorStyle.allCases {
            var styled = deployment
            styled.metricsIndicatorStyle = style
            let card = CombinedServerCard(
                deployment: styled,
                machines: deployment.nodes.map {
                    (host: $0.sshHost,
                     state: ServerHostMetricsState(snapshot: DemoHostMetrics.snapshot(
                        deploymentID: deployment.id, host: $0.sshHost, tick: 720)))
                })
            for inner in Self.innerWidths {
                let demanded = width(of: card, proposing: inner)
                XCTAssertLessThanOrEqual(
                    demanded, inner + 0.5,
                    "\(style.rawValue) at \(inner)pt wants \(demanded)pt")
            }
        }
    }

    // MARK: - The first reading must not resize the card

    func testTheFirstReadingDoesNotResizeTheCard() {
        for deployment in DemoServer.deployments() {
            for style in MetricsIndicatorStyle.allCases {
                var styled = deployment
                styled.metricsIndicatorStyle = style
                let blank = ServerMetricsCard(deployment: styled, host: .vps,
                                              state: ServerHostMetricsState())
                let read = ServerMetricsCard(deployment: styled, host: .vps,
                                             state: sample(deployment))
                for inner in Self.innerWidths + [440 - 32 - 28] {
                    XCTAssertEqual(height(of: blank, proposing: inner),
                                   height(of: read, proposing: inner),
                                   accuracy: 0.5,
                                   "\(deployment.name) / \(style.rawValue) at \(inner)pt "
                                   + "changes height when the first reading lands")
                }
            }
        }
    }

    func testTheTrafficLineKeepsItsShapeWhateverItHolds() {
        func grid(_ up: Double?, _ down: Double?) -> TrafficGrid {
            TrafficGrid(rows: [.init(title: "Network", legend: .network, up: up, down: down),
                               .init(title: "Disk", legend: .disk, up: up, down: down)])
        }
        let blank = grid(nil, nil)
        let small = grid(12_500, 17_900)
        let widest = grid(1_073_000_000, 1_073_000_000)
        let narrowest = CGFloat(320 - 32 - 28) / 2
        let reference = height(of: widest, width: narrowest)
        XCTAssertGreaterThan(reference, 0)
        for (name, row) in [("blank", blank), ("small", small)] {
            XCTAssertEqual(height(of: row, width: narrowest), reference, accuracy: 0.5,
                           "a \(name) traffic line is a different height from a full one — "
                           + "the card changes size when a reading lands")
        }
        XCTAssertLessThanOrEqual(
            idealWidth(of: widest), CGFloat(440 - 32 - 28),
            "the widest readings ask for more width than the widest phone's card has")
        XCTAssertGreaterThan(
            idealWidth(of: widest), narrowest,
            "the worded line already fits half a 320pt row — then the arrow "
            + "fallback under it is never drawn, and this test says nothing "
            + "about which form the cards use")
    }

    private func height(of view: some View, width: CGFloat) -> CGFloat {
        let host = UIHostingController(
            rootView: view.frame(width: width).fixedSize(horizontal: false, vertical: true))
        host.view.backgroundColor = .clear
        return host.sizeThatFits(in: CGSize(width: width,
                                            height: .greatestFiniteMagnitude)).height
    }

    /// The width a view asks for when nothing constrains it
    private func idealWidth(of view: some View) -> CGFloat {
        let host = UIHostingController(rootView: view.fixedSize())
        host.view.backgroundColor = .clear
        return host.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude,
                                            height: CGFloat.greatestFiniteMagnitude)).width
    }

    private static let compactInnerWidths: [CGFloat] =
        [320, 375, 390].map { ($0 - 32 - 10) / 2 }

    /// Large and small, each in every indicator style
    private static let shapes: [(small: Bool, style: MetricsIndicatorStyle)] =
        [false, true].flatMap { small in MetricsIndicatorStyle.allCases.map { (small, $0) } }

    private func styled(_ deployment: Deployment, _ style: MetricsIndicatorStyle) -> Deployment {
        var styled = deployment
        styled.metricsIndicatorStyle = style
        return styled
    }

    private func pairCard(small: Bool, wide: Bool, style: MetricsIndicatorStyle,
                          tick: UInt64 = 720) -> CompactCombinedServerCard {
        let deployment = styled(DemoServer.relayPair(), style)
        return CompactCombinedServerCard(
            deployment: deployment,
            machines: deployment.nodes.map {
                (host: $0.sshHost,
                 state: ServerHostMetricsState(snapshot: DemoHostMetrics.snapshot(
                    deploymentID: deployment.id, host: $0.sshHost, tick: tick)))
            },
            small: small, wide: wide)
    }

    func testNoIndicatorStyleMakesANarrowCardWiderThanItsHalfRow() {
        for (small, style) in Self.shapes {
            for deployment in DemoServer.deployments() {
                let card = CompactServerCard(deployment: styled(deployment, style), host: .vps,
                                             state: sample(deployment), small: small)
                for inner in Self.compactInnerWidths {
                    let demanded = width(of: card, proposing: inner)
                    XCTAssertLessThanOrEqual(
                        demanded, inner + 0.5,
                        "\(deployment.name) / small \(small) / \(style.rawValue) at \(inner)pt wants \(demanded)pt")
                }
            }
        }
    }

    func testNoSmallWideCardIsWiderThanItsRow() {
        for style in MetricsIndicatorStyle.allCases {
            for deployment in DemoServer.deployments() {
                let card = CompactServerCard(deployment: styled(deployment, style), host: .vps,
                                             state: sample(deployment), small: true, wide: true)
                for inner in Self.innerWidths {
                    let demanded = width(of: card, proposing: inner)
                    XCTAssertLessThanOrEqual(demanded, inner + 0.5,
                                             "\(deployment.name) / \(style.rawValue) at \(inner)pt wants \(demanded)pt")
                }
            }
        }
    }

    func testTheNarrowTwoMachineCardFitsToo() {
        for (small, style) in Self.shapes {
            let card = pairCard(small: small, wide: false, style: style)
            for inner in Self.compactInnerWidths {
                let demanded = width(of: card, proposing: inner)
                XCTAssertLessThanOrEqual(
                    demanded, inner + 0.5,
                    "small \(small) / \(style.rawValue) at \(inner)pt wants \(demanded)pt")
            }
        }
        for style in MetricsIndicatorStyle.allCases {
            let card = pairCard(small: true, wide: true, style: style)
            for inner in Self.innerWidths {
                XCTAssertLessThanOrEqual(width(of: card, proposing: inner), inner + 0.5,
                                         "small wide / \(style.rawValue) at \(inner)pt")
            }
        }
    }

    func testSmallCardsTakeAFractionOfTheLargeOnes() {
        for style in MetricsIndicatorStyle.allCases {
            let deployment = styled(DemoServer.deployments()[0], style)
            let state = sample(deployment)
            let half = Self.compactInnerWidths[2]
            let full = Self.innerWidths[2]
            let largeHalf = height(of: CompactServerCard(deployment: deployment, host: .vps, state: state),
                                   proposing: half)
            let smallHalf = height(of: CompactServerCard(deployment: deployment, host: .vps, state: state,
                                                         small: true), proposing: half)
            let largeWide = height(of: ServerMetricsCard(deployment: deployment, host: .vps, state: state),
                                   proposing: full)
            let smallWide = height(of: CompactServerCard(deployment: deployment, host: .vps, state: state,
                                                         small: true, wide: true), proposing: full)
            XCTAssertLessThanOrEqual(smallHalf, largeHalf * 2 / 3, "\(style.rawValue) half: \(smallHalf) vs \(largeHalf)")
            XCTAssertLessThanOrEqual(smallWide, largeWide / 2, "\(style.rawValue) wide: \(smallWide) vs \(largeWide)")
        }
    }

    /// A small card is one height whatever it reads
    func testNoReadingChangesASmallCardsHeight() {
        let ticks: [UInt64] = [0, 97, 720, 4_321, 20_000]
        for style in MetricsIndicatorStyle.allCases {
            for deployment in DemoServer.deployments() {
                for wide in [false, true] {
                    let inner = wide ? Self.innerWidths[0] : Self.compactInnerWidths[0]
                    func card(_ state: ServerHostMetricsState) -> CompactServerCard {
                        CompactServerCard(deployment: styled(deployment, style), host: .vps, state: state,
                                          small: true, wide: wide)
                    }
                    let blank = height(of: card(ServerHostMetricsState()), proposing: inner)
                    for tick in ticks {
                        let read = ServerHostMetricsState(snapshot: DemoHostMetrics.snapshot(
                            deploymentID: deployment.id, host: .vps, tick: tick))
                        XCTAssertEqual(height(of: card(read), proposing: inner), blank, accuracy: 0.5,
                                       "\(deployment.name) / \(style.rawValue) / wide \(wide) / tick \(tick)")
                    }
                }
            }
        }
    }

    /// Card text keeps its size, so rows never drift apart
    func testCardTextIsNeverShrunkToFit() throws {
        let servers = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/Features/Servers")
        for file in ["CompactCardFaces.swift", "CompactServerCard.swift"] {
            let text = try String(contentsOf: servers.appendingPathComponent(file), encoding: .utf8)
            XCTAssertFalse(text.contains("minimumScaleFactor"), "\(file) shrinks text to fit")
        }
    }

    /// Short labels fit their column in every language
    func testEveryShortMetricLabelIsAtMostFiveLetters() throws {
        let catalogue = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: try Data(contentsOf: catalogue))
        let strings = try XCTUnwrap((json as? [String: Any])?["strings"] as? [String: Any])
        for key in ["metric.short.cpu", "metric.short.mem", "metric.short.disk", "metric.short.swap"] {
            let entry = try XCTUnwrap(strings[key] as? [String: Any], key)
            let languages = try XCTUnwrap(entry["localizations"] as? [String: Any], key)
            XCTAssertEqual(languages.count, 28, "\(key) is not in every language")
            for (language, value) in languages {
                let text = ((value as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String ?? ""
                XCTAssertTrue((1...5).contains(text.count), "\(key) in \(language): \"\(text)\"")
            }
        }
    }

    func testTheNarrowCardKeepsRoughlyTheWideCardsHeight() {
        for style in MetricsIndicatorStyle.allCases {
            var deployment = DemoServer.deployments()[0]
            deployment.metricsIndicatorStyle = style
            let state = sample(deployment)
            let wide = height(of: ServerMetricsCard(deployment: deployment, host: .vps,
                                                    state: state),
                              proposing: 390 - 32 - 28)
            let narrow = height(of: CompactServerCard(deployment: deployment, host: .vps,
                                                      state: state),
                                proposing: Self.compactInnerWidths[2])
            XCTAssertEqual(narrow, wide, accuracy: wide / 7,
                           "\(style.rawValue): wide \(wide)pt, narrow \(narrow)pt")
            XCTAssertLessThanOrEqual(narrow, wide + 0.5,
                                     "\(style.rawValue): the half-width card is the TALLER of "
                                     + "the two — \(narrow)pt against \(wide)")
        }
    }

    private func height(of view: some View, proposing width: CGFloat) -> CGFloat {
        let host = UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
        host.view.backgroundColor = .clear
        return host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
    }

    func testTheTrafficLineNeverAsksForMoreWidthThanItIsOffered() {
        func rows(_ up: Double?, _ down: Double?) -> [TrafficGrid.Row] {
            [.init(title: "Network", legend: .network, up: up, down: down),
             .init(title: "Disk", legend: .disk, up: up, down: down)]
        }
        var readings: [(String, [TrafficGrid.Row])] = [
            ("blank", rows(nil, nil)),
            ("small", rows(12_500, 17_900)),
            ("widest", rows(1_073_000_000, 1_073_000_000))]
        for deployment in DemoServer.deployments() {
            readings.append((deployment.name, TrafficGrid.rows(
                for: DemoHostMetrics.snapshot(deploymentID: deployment.id,
                                              host: .vps, tick: 720))))
        }
        for (name, row) in readings {
            for compact in [true, false] {
                let line = TrafficGrid(rows: row, compact: compact)
                for offered in stride(from: CGFloat(90), through: 400, by: 1) {
                    XCTAssertLessThanOrEqual(
                        width(of: line, proposing: offered), offered + 0.5,
                        "\(name), \(compact ? "compact" : "wide") at \(offered)pt wants "
                        + "\(width(of: line, proposing: offered))pt")
                }
            }
        }
    }

    private func width(of view: some View, proposing width: CGFloat) -> CGFloat {
        let host = UIHostingController(rootView: view)
        host.view.backgroundColor = .clear
        return host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).width
    }
}
