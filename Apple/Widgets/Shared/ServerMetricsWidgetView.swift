import SwiftUI
import VPNTunnel
import WidgetKit

/// One server: load, and on the large size everything else
struct ServerMetricsWidgetView: View {
    let entry: ServerMetricsEntry
    /// The size to draw, when not inside WidgetKit
    var familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var environmentFamily

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        if let server = entry.server, let reading = server.metrics {
            content(server, reading)
                .widgetURL(AppLink.url(for: .server(server.id)))
        } else {
            empty
        }
    }

    @ViewBuilder
    private func content(_ server: FleetSnapshot.Server, _ reading: FleetSnapshot.Reading) -> some View {
        switch family {
        #if os(iOS)
        case .accessoryCircular: ServerGauge(reading: reading)
        case .accessoryRectangular: ServerAccessoryRows(server: server, reading: reading)
        case .accessoryInline:
            Text(verbatim: "\(server.name) · CPU \(ServerMetricsPresentation.percent(reading.cpuPercent))")
        #endif
        case .systemLarge: ServerOverview(server: server, reading: reading)
        case .systemMedium: ServerMediumCard(server: server, reading: reading)
        default: ServerSmallCard(server: server, reading: reading)
        }
    }

    @ViewBuilder
    private var empty: some View {
        switch family {
        #if os(iOS)
        case .accessoryCircular, .accessoryRectangular, .accessoryInline:
            Image(systemName: "server.rack")
        #endif
        default:
            WidgetEmptyState(symbol: "server.rack",
                             title: entry.available ? "No reading yet" : "Open gryonixNexus",
                             message: entry.available
                                ? "Open a server's dashboard once and its load appears here."
                                : "This build cannot share readings with its widgets yet.")
        }
    }
}

/// The server's verdict from its readings
private func verdict(_ server: FleetSnapshot.Server) -> FleetPresentation.Verdict {
    if server.failure != nil { return .bad }
    if let services = server.services, services.needingAttention > 0 { return .attention }
    return .well
}

/// The machine line, when shown and different
private func machine(_ server: FleetSnapshot.Server, _ reading: FleetSnapshot.Reading) -> String? {
    guard WidgetPalette.style.showsMachine, reading.machineLabel != server.name else { return nil }
    return reading.machineLabel
}

private struct ServerSmallCard: View {
    let server: FleetSnapshot.Server
    let reading: FleetSnapshot.Reading

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            WidgetHeader(symbol: "server.rack", title: server.name, verdict: verdict(server))
            MetricRow(name: "metric.short.cpu", percent: reading.cpuPercent, segments: 10)
            MetricRow(name: "metric.short.mem", percent: reading.memoryPercent, segments: 10)
            MetricRow(name: "metric.short.disk", percent: reading.diskPercent, segments: 10)
            Spacer(minLength: 0)
            UpdatedFooter(takenAt: reading.takenAt)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct ServerMediumCard: View {
    let server: FleetSnapshot.Server
    let reading: FleetSnapshot.Reading

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                WidgetHeader(symbol: "server.rack", title: server.name, verdict: verdict(server))
                if let machine = machine(server, reading) {
                    Text(verbatim: machine).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                ServicesLine(services: server.services)
                UpdatedFooter(takenAt: reading.takenAt)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 8) {
                MetricRow(name: "metric.short.cpu", percent: reading.cpuPercent, segments: 12)
                MetricRow(name: "metric.short.mem", percent: reading.memoryPercent,
                          detail: ServerBytes.text(reading.memTotalBytes), segments: 12)
                MetricRow(name: "metric.short.disk", percent: reading.diskPercent,
                          detail: ServerBytes.text(reading.diskTotalBytes), segments: 12)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

/// Everything known about one server, on the large size
private struct ServerOverview: View {
    let server: FleetSnapshot.Server
    let reading: FleetSnapshot.Reading

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetHeader(symbol: "server.rack", title: server.name, verdict: verdict(server))
            MetricRow(name: "metric.short.cpu", percent: reading.cpuPercent, segments: 24)
            MetricRow(name: "metric.short.mem", percent: reading.memoryPercent,
                      detail: ServerBytes.text(reading.memTotalBytes), segments: 24)
            MetricRow(name: "metric.short.disk", percent: reading.diskPercent,
                      detail: ServerBytes.text(reading.diskTotalBytes), segments: 24)
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    servicesTile
                    securityTile
                }
                GridRow {
                    backupsTile
                    updatesTile
                }
            }
            Spacer(minLength: 0)
            UpdatedFooter(takenAt: reading.takenAt)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var servicesTile: some View {
        let services = server.services
        return StatTile(symbol: "square.stack.3d.up",
                        value: services.map { "\($0.total - $0.needingAttention)/\($0.total)" } ?? "—",
                        caption: "Services running",
                        verdict: services.map { $0.allWell ? .well : .attention } ?? .unknown)
    }

    private var securityTile: some View {
        StatTile(symbol: "shield.lefthalf.filled",
                 value: server.security.map { "\($0.alertsLast24h)" } ?? "—",
                 caption: "Attacks today",
                 verdict: FleetPresentation.securityVerdict(server.security))
    }

    private var backupsTile: some View {
        StatTile(symbol: "externaldrive.badge.timemachine",
                 value: server.backups.map(FleetPresentation.cadence) ?? "—",
                 caption: "Backups",
                 verdict: FleetPresentation.backupsVerdict(server.backups))
    }

    private var updatesTile: some View {
        StatTile(symbol: "arrow.down.circle",
                 value: server.updates.map { "\($0.waiting)" } ?? "—",
                 caption: "Updates waiting",
                 verdict: FleetPresentation.updatesVerdict(server.updates))
    }
}

/// "12 services · 1 needs attention"
private struct ServicesLine: View {
    let services: FleetSnapshot.ServicesSummary?

    var body: some View {
        if let services {
            Label {
                Text(services.needingAttention == 0
                     ? "\(services.total) services, all running"
                     : "\(services.needingAttention) of \(services.total) need attention")
            } icon: {
                Image(systemName: services.allWell ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(services.allWell ? .green : .orange)
            }
            .font(.caption2)
            .lineLimit(1)
        }
    }
}

#if os(iOS)
/// The CPU as a ring, for the lock screen
private struct ServerGauge: View {
    let reading: FleetSnapshot.Reading

    var body: some View {
        Gauge(value: min(max(reading.cpuPercent ?? 0, 0), 100), in: 0...100) {
            Text(verbatim: "CPU")
        } currentValueLabel: {
            Text(verbatim: "\(Int((reading.cpuPercent ?? 0).rounded()))")
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }
}

/// Three thin bars, for the lock screen
private struct ServerAccessoryRows: View {
    let server: FleetSnapshot.Server
    let reading: FleetSnapshot.Reading

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: server.name).font(.caption.weight(.semibold)).lineLimit(1)
            row("CPU", reading.cpuPercent)
            row("RAM", reading.memoryPercent)
            row("Disk", reading.diskPercent)
        }
    }

    private func row(_ name: LocalizedStringKey, _ percent: Double?) -> some View {
        HStack(spacing: 4) {
            Text(name).font(.caption2).frame(width: 30, alignment: .leading)
            Gauge(value: min(max(percent ?? 0, 0), 100), in: 0...100) { EmptyView() }
                .gaugeStyle(.accessoryLinearCapacity)
            Text(verbatim: ServerMetricsPresentation.percent(percent)).font(.caption2.monospacedDigit())
        }
    }
}
#endif

/// Bytes as "8 GB"
enum ServerBytes {
    static func text(_ bytes: Int64) -> String? {
        guard bytes > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .memory)
    }
}

/// What the timeline hands the view
struct ServerMetricsEntry: TimelineEntry {
    let date: Date
    let server: FleetSnapshot.Server?
    let available: Bool
}
