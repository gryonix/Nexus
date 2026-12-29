import CryptoKit
import Foundation

/// Turns a server's agent summary into widget readings
public enum WidgetSummary {
    public static let kind = "gnx.widgets"

    /// Which machine of the deployment sent the summary
    public struct Machine: Codable, Sendable, Equatable {
        public let label: String
        public let isServicesMachine: Bool

        public init(label: String, isServicesMachine: Bool) {
            self.label = label
            self.isServicesMachine = isServicesMachine
        }
    }

    /// The readings the summary carries, over what the server had
    public static func apply(_ gnx: [String: Any], at: Date, machine: Machine? = nil,
                             to server: inout FleetSnapshot.Server) {
        if let reading = reading(gnx, at: at, label: machine?.label ?? server.name) {
            server.record(reading, isServicesMachine: machine?.isServicesMachine ?? true)
        }
        guard machine?.isServicesMachine ?? true else { return }
        if let part = gnx["services"] as? [String: Any], let total = int(part["total"]), total > 0 {
            let attention = int(part["attention"]) ?? 0
            // The feed has counts only; names the app read stay.
            let known = server.services?.down.flatMap { $0.count == attention ? $0 : nil }
            server.services = .init(total: total, needingAttention: attention, takenAt: at, down: known)
        }
        if let part = gnx["security"] as? [String: Any] {
            server.security = .init(isPresent: flag(part["present"]), engineRunning: flag(part["engine"]),
                                    bouncerRunning: flag(part["bouncer"]), alertsLast24h: int(part["alerts"]) ?? 0,
                                    localBans: int(part["bans"]) ?? 0,
                                    communityBlocklistIPs: int(part["blocklist"]) ?? 0, takenAt: at)
        }
        if let part = gnx["backups"] as? [String: Any] {
            server.backups = .init(isOn: flag(part["on"]), everyHours: int(part["every_hours"]),
                                   everyDays: int(part["every_days"]), servicesCovered: int(part["services"]) ?? 0,
                                   retention: int(part["retention"]) ?? 0, takenAt: at)
        }
    }

    /// The time the agent took the summary
    public static func date(of gnx: [String: Any]) -> Date {
        (gnx["at"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) } ?? Date()
    }

    private static func reading(_ gnx: [String: Any], at: Date, label: String) -> FleetSnapshot.Reading? {
        guard let part = gnx["metrics"] as? [String: Any], let memTotal = int64(part["mem_total"]) else { return nil }
        return .init(cpuPercent: (part["cpu"] as? NSNumber)?.doubleValue,
                     memUsedBytes: int64(part["mem_used"]) ?? 0, memTotalBytes: memTotal,
                     diskUsedBytes: int64(part["disk_used"]) ?? 0,
                     diskTotalBytes: int64(part["disk_total"]) ?? 0,
                     machineLabel: label, takenAt: at)
    }

    private static func int(_ value: Any?) -> Int? { (value as? NSNumber)?.intValue }
    private static func int64(_ value: Any?) -> Int64? { (value as? NSNumber)?.int64Value }
    private static func flag(_ value: Any?) -> Bool { (value as? NSNumber)?.boolValue ?? false }
}

/// Where the widgets read summaries from the relays
public struct WidgetFeedConfig: Codable, Sendable, Equatable {
    /// One relay server ID, resolved to the app's deployment
    public struct Target: Codable, Sendable, Equatable {
        public var deploymentID: UUID
        public var name: String
        public var machine: WidgetSummary.Machine
        public var machineLabels: [String]
        /// Hex key the server seals its summaries with
        public var key: String?

        public init(deploymentID: UUID, name: String, machine: WidgetSummary.Machine, machineLabels: [String],
                    key: String? = nil) {
            self.deploymentID = deploymentID
            self.name = name
            self.machine = machine
            self.machineLabels = machineLabels
            self.key = key
        }
    }

    public var relays: [String] = []
    public var deviceToken: String?
    public var deviceSecret: String?
    public var targets: [String: Target] = [:]
    /// WidgetKit's token, and whether every relay has it
    public var widgetToken: String?
    public var widgetTokenSent = false
    public var lastFetch: Date?

    public init() {}
}

/// Copies the newest relay summaries into the snapshot
public struct WidgetFeed: Sendable {
    private let file: SharedJSONFile<WidgetFeedConfig>
    private let snapshots: FleetSnapshotStore
    private let session: URLSession

    /// Fetches closer together than this share one answer
    public static let minimumGap: TimeInterval = 60

    public init(fileURL: URL? = nil, snapshots: FleetSnapshotStore = FleetSnapshotStore(),
                session: URLSession = .shared) {
        self.file = fileURL.map { SharedJSONFile(url: $0) } ?? SharedJSONFile(name: "widget-feed.json")
        self.snapshots = snapshots
        self.session = session
    }

    public func read() -> WidgetFeedConfig? { file.read() }

    /// Changes the stored config, writing only real changes
    @discardableResult
    public func update(_ change: (inout WidgetFeedConfig) -> Void) -> WidgetFeedConfig {
        var config = file.read() ?? WidgetFeedConfig()
        let before = config
        change(&config)
        if config != before { file.write(config) }
        return config
    }

    /// Takes newer relay summaries; true when the snapshot changed
    @discardableResult
    public func refresh(now: Date = Date()) async -> Bool {
        let feed = self
        return await Flight.shared.run { await feed.fetch(now: now) }
    }

    private func fetch(now: Date) async -> Bool {
        guard let config = file.read(), let device = config.deviceToken, let secret = config.deviceSecret,
              !config.targets.isEmpty else { return false }
        if let last = config.lastFetch, now.timeIntervalSince(last) < Self.minimumGap { return false }
        update { $0.lastFetch = now }
        var changed = false
        for relay in config.relays {
            for item in await summaries(relay: relay, device: device, secret: secret) {
                guard let gnx = Self.open(item, targets: config.targets) else { continue }
                changed = take(gnx, targets: config.targets) || changed
            }
        }
        return changed
    }

    /// One summary into the snapshot, unless already newer
    @discardableResult
    func take(_ gnx: [String: Any], targets: [String: WidgetFeedConfig.Target]) -> Bool {
        guard gnx["kind"] as? String == WidgetSummary.kind, let serverID = gnx["server_id"] as? String,
              let target = targets[serverID] else { return false }
        let at = WidgetSummary.date(of: gnx)
        let known = snapshots.read()?.servers.first { $0.id == target.deploymentID }
        if let known, Self.newest(of: known, machine: target.machine).map({ $0 >= at }) ?? false { return false }
        return snapshots.updateServer(id: target.deploymentID, name: target.name) { server in
            server.expectMachines(target.machineLabels)
            WidgetSummary.apply(gnx, at: at, machine: target.machine, to: &server)
        }
    }

    /// The relay's sealed blob, opened with the server's key
    static func open(_ item: [String: Any], targets: [String: WidgetFeedConfig.Target]) -> [String: Any]? {
        guard let serverID = item["server_id"] as? String, let hex = targets[serverID]?.key,
              let keyBytes = bytes(hex: hex), keyBytes.count == 32,
              let text = item["sealed"] as? String, let blob = Data(base64Encoded: text),
              let box = try? ChaChaPoly.SealedBox(combined: blob),
              let plain = try? ChaChaPoly.open(box, using: SymmetricKey(data: keyBytes),
                                               authenticating: Data(serverID.utf8)),
              let gnx = try? JSONSerialization.jsonObject(with: plain) as? [String: Any],
              gnx["server_id"] as? String == serverID else { return nil }
        return gnx
    }

    private static func bytes(hex: String) -> Data? {
        guard hex.count % 2 == 0 else { return nil }
        var data = Data(capacity: hex.count / 2)
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            data.append(byte)
            index = next
        }
        return data
    }

    private static func newest(of server: FleetSnapshot.Server, machine: WidgetSummary.Machine) -> Date? {
        if let machines = server.machines, let line = machines.first(where: { $0.label == machine.label }) {
            return line.reading?.takenAt
        }
        return server.newestReadingDate
    }

    private func summaries(relay: String, device: String, secret: String) async -> [[String: Any]] {
        guard let url = URL(string: "\(relay)/v1/devices/\(device)/widgets") else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue(secret, forHTTPHeaderField: "x-gryonix-device-secret")
        guard let (data, response) = try? await session.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        return json["servers"] as? [[String: Any]] ?? []
    }

    /// Hands WidgetKit's token to every relay
    @discardableResult
    public func registerWidgetToken(_ token: String? = nil) async -> Bool {
        let config = update { config in
            if let token, token != config.widgetToken {
                config.widgetToken = token
                config.widgetTokenSent = false
            }
        }
        guard !config.widgetTokenSent, let widget = config.widgetToken, let device = config.deviceToken,
              let secret = config.deviceSecret, !config.relays.isEmpty else { return false }
        var allTook = true
        for relay in config.relays {
            allTook = await put(relay: relay, device: device, secret: secret, widget: widget) && allTook
        }
        if allTook { update { if $0.widgetToken == widget { $0.widgetTokenSent = true } } }
        return allTook
    }

    private func put(relay: String, device: String, secret: String, widget: String) async -> Bool {
        guard let url = URL(string: "\(relay)/v1/devices/\(device)/widgets"),
              let body = try? JSONSerialization.data(withJSONObject: ["widget_token": widget]) else { return false }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = "PUT"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(secret, forHTTPHeaderField: "x-gryonix-device-secret")
        guard let (_, response) = try? await session.data(for: request),
              let status = (response as? HTTPURLResponse)?.statusCode else { return false }
        // 403: no server on that relay holds this phone
        return status == 204 || status == 403
    }
}

/// Widgets reloading together share one fetch
private actor Flight {
    static let shared = Flight()
    private var running: Task<Bool, Never>?

    func run(_ work: @escaping @Sendable () async -> Bool) async -> Bool {
        if let running { return await running.value }
        let task = Task { await work() }
        running = task
        let result = await task.value
        running = nil
        return result
    }
}
