import SwiftUI
import VPNTunnel
import WidgetKit

struct FleetStatusCard: View {
    let verdict: FleetPresentation.Verdict
    let title: LocalizedStringKey
    var symbol = "server.rack"
    let headline: String
    var detail: String?
    var age: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.tint))
                    .widgetAccentable()
                Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer(minLength: 2)
                Image(systemName: FleetPresentation.symbol(verdict))
                    .foregroundStyle(FleetPresentation.tint(verdict))
            }
            Spacer(minLength: 0)
            Text(verbatim: headline)
                .font(.title2.weight(.bold))
                .minimumScaleFactor(0.6)
                .lineLimit(2)
                .contentTransition(.numericText())
            if let detail {
                Text(verbatim: detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            if WidgetPalette.style.showsUpdated, let age {
                Text(verbatim: age).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// What a widget says when it has been given nothing
struct FleetUnavailableCard: View {
    let title: LocalizedStringKey
    let available: Bool

    var body: some View {
        WidgetEmptyState(symbol: "server.rack",
                         title: available ? "Nothing read yet" : "Open gryonixNexus",
                         message: available
                            ? "Open a server once and this fills in."
                            : "This build cannot share readings with its widgets yet.")
    }
}

/// One machine's line in the fleet list
struct FleetMachineLine: Identifiable {
    let server: FleetSnapshot.Server
    /// "VPS" or "Local", nil for a one-machine server
    let label: String?
    let reading: FleetSnapshot.Reading?

    var id: String { "\(server.id.uuidString)|\(label ?? "")" }

    /// One line per machine, in the servers' order
    static func lines(_ servers: [FleetSnapshot.Server]) -> [FleetMachineLine] {
        servers.flatMap { server -> [FleetMachineLine] in
            guard let machines = server.machines, machines.count > 1 else {
                return [FleetMachineLine(server: server, label: nil, reading: server.metrics)]
            }
            return machines.map { FleetMachineLine(server: server, label: $0.label, reading: $0.reading) }
        }
    }

    /// The reading, unless the machine went quiet
    var freshReading: FleetSnapshot.Reading? {
        reading.flatMap { $0.isSilent() ? nil : $0 }
    }

    var isSilent: Bool {
        label == nil ? server.isSilent() : reading.map { $0.isSilent() } ?? false
    }
}

/// One server in a list: dot, name, CPU bar
struct FleetServerRow: View {
    let line: FleetMachineLine
    private var server: FleetSnapshot.Server { line.server }

    var body: some View {
        Link(destination: AppLink.url(for: .server(server.id))) {
            HStack(spacing: 8) {
                Circle().fill(dotColour).frame(width: 7, height: 7)
                name.frame(maxWidth: .infinity, alignment: .leading)
                SegmentBar(percent: line.freshReading?.cpuPercent, segments: 8)
                    .frame(width: 64)
                Text(verbatim: ServerMetricsPresentation.percent(line.freshReading?.cpuPercent))
                    .font(.caption2.monospacedDigit())
                    .frame(width: 34, alignment: .trailing)
            }
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private var name: some View {
        HStack(spacing: 4) {
            Text(verbatim: server.name).font(.caption.weight(.semibold)).lineLimit(1)
            if let label = line.label {
                Text(verbatim: label).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    .layoutPriority(1)
            }
        }
    }

    private var dotColour: Color {
        if server.failure != nil { return .red }
        if line.isSilent || (line.label != nil && line.reading == nil) { return .secondary }
        if let services = server.services, services.needingAttention > 0 { return .orange }
        return server.hasAnyReading ? .green : .secondary
    }
}

// MARK: - The four

struct FleetHealthWidgetView: View {
    let entry: FleetEntry
    /// The size to draw, when not inside WidgetKit
    var familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var environmentFamily

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        let snapshot = entry.snapshot
        if let snapshot, !snapshot.servers.isEmpty {
            switch family {
            case .systemMedium: list(snapshot, rows: 4)
            case .systemLarge: list(snapshot, rows: 9)
            #if os(iOS)
            case .accessoryRectangular, .accessoryInline: accessory(snapshot)
            #endif
            default: card(snapshot)
            }
        } else {
            FleetUnavailableCard(title: "Fleet", available: entry.available)
        }
    }

    private func card(_ snapshot: FleetSnapshot) -> some View {
        FleetStatusCard(
            verdict: FleetPresentation.fleetVerdict(snapshot),
            title: "Fleet",
            symbol: "square.stack.3d.up",
            headline: headline(snapshot),
            detail: detail(snapshot),
            age: FleetPresentation.age(snapshot.oldestReadingAge))
    }

    private func list(_ snapshot: FleetSnapshot, rows: Int) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            WidgetHeader(symbol: "square.stack.3d.up", title: headline(snapshot),
                         verdict: FleetPresentation.fleetVerdict(snapshot))
            ForEach(FleetMachineLine.lines(snapshot.servers).prefix(rows)) { FleetServerRow(line: $0) }
            Spacer(minLength: 0)
            HStack {
                Text(verbatim: detail(snapshot)).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 4)
                if WidgetPalette.style.showsUpdated, let age = FleetPresentation.age(snapshot.oldestReadingAge) {
                    Text(verbatim: age).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    #if os(iOS)
    @ViewBuilder
    private func accessory(_ snapshot: FleetSnapshot) -> some View {
        if family == .accessoryInline {
            Text(verbatim: headline(snapshot))
        } else {
            VStack(alignment: .leading, spacing: 1) {
                Label(headline(snapshot), systemImage: FleetPresentation.symbol(FleetPresentation.fleetVerdict(snapshot)))
                    .font(.caption.weight(.semibold))
                Text(verbatim: detail(snapshot)).font(.caption2).lineLimit(2)
            }
        }
    }
    #endif

    private func headline(_ snapshot: FleetSnapshot) -> String {
        guard !snapshot.serversWithServiceReadings.isEmpty else {
            return String(localized: "\(snapshot.servers.count) servers")
        }
        return snapshot.servicesNeedingAttention == 0
            ? String(localized: "All well")
            : String(localized: "\(snapshot.servicesNeedingAttention) need attention")
    }

    private func detail(_ snapshot: FleetSnapshot) -> String {
        var parts = [String(localized: "\(snapshot.totalServices) services on \(snapshot.serversWithServiceReadings.count) servers")]
        if snapshot.unreachableServerCount > 0 {
            parts.append(String(localized: "\(snapshot.unreachableServerCount) unreachable"))
        }
        return parts.joined(separator: " · ")
    }
}

struct SecurityWidgetView: View {
    let entry: ServerSectionEntry

    var body: some View {
        if let server = entry.server, let security = server.security {
            FleetStatusCard(
                verdict: FleetPresentation.securityVerdict(security),
                title: "Security",
                symbol: "shield.lefthalf.filled",
                headline: security.isPresent
                    ? String(localized: "\(security.alertsLast24h) attacks today")
                    : String(localized: "Not set up"),
                detail: detail(security, server: server),
                age: FleetPresentation.age(security.age))
        } else {
            FleetUnavailableCard(title: "Security", available: entry.available)
        }
    }

    private func detail(_ security: FleetSnapshot.SecuritySummary,
                        server: FleetSnapshot.Server) -> String {
        guard security.isPresent else { return server.name }
        if !security.isGuarding {
            return String(localized: "Installed but not blocking")
        }
        return String(localized: "\(security.localBans) banned · \(server.name)")
    }
}

struct BackupsWidgetView: View {
    let entry: ServerSectionEntry

    var body: some View {
        if let server = entry.server, let backups = server.backups {
            FleetStatusCard(
                verdict: FleetPresentation.backupsVerdict(backups),
                title: "Backups",
                symbol: "externaldrive.badge.timemachine",
                headline: FleetPresentation.cadence(backups),
                detail: detail(backups, server: server),
                age: FleetPresentation.age(backups.age))
        } else {
            FleetUnavailableCard(title: "Backups", available: entry.available)
        }
    }

    private func detail(_ backups: FleetSnapshot.BackupsSummary,
                        server: FleetSnapshot.Server) -> String {
        guard backups.isOn else { return String(localized: "Nothing is backed up automatically") }
        guard backups.servicesCovered > 0 else {
            return String(localized: "Scheduled, but no services chosen")
        }
        return String(localized: "\(backups.servicesCovered) services · keeps \(backups.retention)")
    }
}

struct UpdatesWidgetView: View {
    let entry: ServerSectionEntry

    var body: some View {
        if let server = entry.server, let updates = server.updates {
            FleetStatusCard(
                verdict: FleetPresentation.updatesVerdict(updates),
                title: "Updates",
                symbol: "arrow.down.circle",
                headline: updates.waiting == 0
                    ? String(localized: "Up to date")
                    : String(localized: "\(updates.waiting) waiting"),
                detail: String(localized: "\(updates.checked) checked · \(server.name)"),
                age: FleetPresentation.age(updates.age))
        } else {
            FleetUnavailableCard(title: "Updates", available: entry.available)
        }
    }
}

// MARK: - Entries

struct FleetEntry: TimelineEntry {
    let date: Date
    let snapshot: FleetSnapshot?
    let available: Bool
}

/// One server, for the three widgets that are about one
struct ServerSectionEntry: TimelineEntry {
    let date: Date
    let server: FleetSnapshot.Server?
    let available: Bool
}
