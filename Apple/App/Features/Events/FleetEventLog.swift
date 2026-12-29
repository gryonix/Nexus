import Foundation
import ServerControl

/// The events kept on this device
@MainActor
final class FleetEventLog: ObservableObject {
    static let shared = FleetEventLog()

    private struct Saved: Codable {
        var events: [FleetEvent] = []
        var baseline: [UUID: [String]] = [:]
        var seenUpTo: Date = .distantPast
        var notificationIDs: [String] = []
    }

    @Published private(set) var events: [FleetEvent] = []
    @Published private(set) var seenUpTo: Date = .distantPast
    private var baseline: FleetEventDetector.Baseline = [:]
    private var notificationIDs: [String] = []
    private let file: URL?

    init(file: URL? = FleetEventLog.defaultFile) {
        self.file = file
        load()
    }

    var unseenCount: Int { events.filter { $0.date > seenUpTo }.count }

    /// Notes health changes since the last look
    func observe(_ facts: [ServerHealthFacts], names: [UUID: String], now: Date = Date()) {
        let (found, next) = FleetEventDetector.changes(from: baseline, to: facts, names: names, at: now)
        guard !found.isEmpty || next != baseline else { return }
        baseline = next
        append(found, now: now)
    }

    func recordOperation(title: String, server: String, serverID: UUID?, error: String?, now: Date = Date()) {
        append([FleetEvent(date: now, kind: error == nil ? .operationSucceeded : .operationFailed,
                           server: server, serverID: serverID, title: title, detail: error)], now: now)
    }

    /// A delivered notification, once per identifier
    func recordNotification(id: String, title: String, body: String, serverID: UUID?,
                            server: String, date: Date) {
        guard !notificationIDs.contains(id), !title.isEmpty else { return }
        notificationIDs = Array((notificationIDs + [id]).suffix(200))
        append([FleetEvent(date: date, kind: .notification, server: server, serverID: serverID,
                           title: title, detail: body.isEmpty ? nil : body)], now: Date())
    }

    func markSeen(now: Date = Date()) {
        guard seenUpTo < now else { return }
        seenUpTo = now
        save()
    }

    fileprivate func append(_ new: [FleetEvent], now: Date) {
        events = FleetEventDetector.pruned(events + new, now: now)
        save()
    }

    private func load() {
        guard let file, let data = try? Data(contentsOf: file),
              let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        events = saved.events
        seenUpTo = saved.seenUpTo
        notificationIDs = saved.notificationIDs
        baseline = saved.baseline.mapValues { Set($0.compactMap(ServerProblem.init(rawValue:))) }
    }

    private func save() {
        guard let file else { return }
        let saved = Saved(events: events, baseline: baseline.mapValues { $0.map(\.rawValue).sorted() },
                          seenUpTo: seenUpTo, notificationIDs: notificationIDs)
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? JSONEncoder().encode(saved).write(to: file, options: .atomic)
    }

    nonisolated static var defaultFile: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("fleet-events.json")
    }
}

#if DEBUG
extension FleetEventLog {
    /// Sample events for screenshots
    func seedDemo(servers: [Deployment], now: Date = Date()) {
        guard let first = servers.first else { return }
        let id = first.id, name = first.name
        let samples = [
            FleetEvent(date: now.addingTimeInterval(-120), kind: .problemStarted, server: name, serverID: id,
                       problem: ServerProblem.serviceDown.rawValue),
            FleetEvent(date: now.addingTimeInterval(-90), kind: .problemCleared, server: name, serverID: id,
                       problem: ServerProblem.serviceDown.rawValue),
            FleetEvent(date: now.addingTimeInterval(-3_600), kind: .operationSucceeded, server: name, serverID: id,
                       title: UIL10n.string("Updates")),
            FleetEvent(date: now.addingTimeInterval(-7_200), kind: .operationFailed, server: name, serverID: id,
                       title: "Backup", detail: "Disk full on the backup target"),
        ]
        append(samples, now: now)
    }
}
#endif
