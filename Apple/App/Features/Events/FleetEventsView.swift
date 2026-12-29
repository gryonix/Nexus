import ServerControl
import SwiftUI

/// Everything that happened to the servers, newest first
struct FleetEventsView: View {
    @ObservedObject private var log = FleetEventLog.shared
    @State private var serverFilter: String?
    var onOpen: (UUID) -> Void = { _ in }

    private var shown: [FleetEvent] {
        guard let serverFilter else { return log.events }
        return log.events.filter { $0.server == serverFilter }
    }

    private var servers: [String] {
        Array(Set(log.events.map(\.server).filter { !$0.isEmpty })).sorted()
    }

    var body: some View {
        GroupedList {
            Section {
                ForEach(shown) { event in
                    Button { if let id = event.serverID { onOpen(id) } } label: {
                        FleetEventRow(event: event)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .overlay {
            if shown.isEmpty {
                ContentUnavailableView("All quiet", systemImage: "checkmark.seal",
                                       description: Text("Servers going down or coming back, operations and alerts appear here."))
            }
        }
        .toolbar {
            if servers.count > 1 {
                ToolbarItem(placement: .primaryAction) { filterMenu }
            }
        }
        .screenTitle("Events")
        .onAppear { log.markSeen() }
        .onDisappear { log.markSeen() }
    }

    private var filterMenu: some View {
        Menu {
            Picker("Server", selection: $serverFilter) {
                Text("All servers").tag(String?.none)
                ForEach(servers, id: \.self) { Text(verbatim: $0).tag(String?.some($0)) }
            }
        } label: {
            ToolbarIcon("Server", systemImage: "line.3.horizontal.decrease")
        }
    }
}

/// One line of the events list
struct FleetEventRow: View {
    let event: FleetEvent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: FleetEventText.symbol(event))
                .foregroundStyle(FleetEventText.tint(event))
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: FleetEventText.headline(event)).font(.body)
                if let detail = FleetEventText.detail(event) {
                    Text(verbatim: detail).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                }
                Text(verbatim: FleetEventText.footnote(event)).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

/// Events as their own section on the bar
struct EventsTabView: View {
    var body: some View {
        PaneStack {
            FleetEventsView { id in
                AppNavigator.shared.show(.servers)
                AppNavigator.shared.openServer(id)
            }
            .sectionToolbar(.events)
        }
    }
}
