// Small card bodies: four readings on one grid, the network beside.

import ServerControl
import SwiftUI

/// Four readings in rows of names, numbers and indicators
struct SmallMetricsGrid: View {
    let snapshot: HostMetricsSnapshot?
    let indicator: MetricsIndicatorStyle

    private var metrics: [MetricDatum] { MetricDatum.all(for: snapshot) }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 2) {
            GridRow {
                ForEach(metrics) { metric in
                    Text(verbatim: metric.shortLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .cell()
                }
            }
            GridRow {
                ForEach(metrics) { SmallMetricNumber(metric: $0).cell() }
            }
            if indicator != .minimal {
                GridRow {
                    ForEach(metrics) { SmallIndicator(fraction: $0.fraction, style: indicator).cell() }
                }
            }
        }
        .lineLimit(1)
    }
}

private extension View {
    /// An equal share of the row
    func cell() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A reading's number, coloured once the load is high
struct SmallMetricNumber: View {
    let metric: MetricDatum

    var body: some View {
        Text(verbatim: metric.percent.map { String(Int($0.rounded())) } ?? "—")
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .contentTransition(.numericText())
            .foregroundStyle(tone)
            .fixedSize()
    }

    private var tone: Color {
        guard let fraction = metric.fraction else { return .secondary }
        return fraction < 0.6 ? .primary : LoadColor.tint(for: fraction)
    }
}

/// The load drawn small, in the app's chosen style
struct SmallIndicator: View {
    let fraction: Double?
    let style: MetricsIndicatorStyle

    var body: some View {
        switch style {
        case .bars: SegmentedGaugeBar(fraction: fraction ?? 0, segmentCount: 6)
        case .track: ThinLoadBar(fraction: fraction, height: 3)
        case .rings: MiniRing(fraction: fraction)
        case .minimal: EmptyView()
        }
    }
}

/// A small ring filled to the load
struct MiniRing: View {
    let fraction: Double?

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.1), lineWidth: 3)
            if let fraction {
                Circle()
                    .trim(from: 0, to: fraction.clamped(to: 0...1))
                    .stroke(LoadColor.tint(for: fraction), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: 14, height: 14)
        .padding(1.5)
    }
}

/// A flat capsule filled to the load
struct ThinLoadBar: View {
    let fraction: Double?
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.1))
                if let fraction {
                    Capsule()
                        .fill(LoadColor.tint(for: fraction))
                        .frame(width: geo.size.width * fraction.clamped(to: 0...1))
                }
            }
        }
        .frame(height: height)
    }
}

/// Sent and received rates as short text
enum CompactNetText {
    static func up(_ snapshot: HostMetricsSnapshot?) -> String {
        "↑ " + rate(snapshot?.netSentPerSecond)
    }

    static func down(_ snapshot: HostMetricsSnapshot?) -> String {
        "↓ " + rate(snapshot?.netReceivedPerSecond)
    }

    private static func rate(_ value: Double?) -> String {
        value.map { MetricsFormat.bytes(Int64($0)) } ?? "—"
    }
}

/// The network rates on one line, truncated before it grows
struct CompactNetLine: View {
    let snapshot: HostMetricsSnapshot?

    var body: some View {
        Text(verbatim: "\(CompactNetText.up(snapshot))  \(CompactNetText.down(snapshot))")
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

/// Network rates stacked in a set width
struct CompactNetStack: View {
    let snapshot: HostMetricsSnapshot?
    @ScaledMetric(relativeTo: .caption2) private var width: CGFloat = 60

    var body: some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(verbatim: CompactNetText.up(snapshot))
            Text(verbatim: CompactNetText.down(snapshot))
        }
        .font(.caption2)
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .frame(width: width, alignment: .trailing)
    }
}
