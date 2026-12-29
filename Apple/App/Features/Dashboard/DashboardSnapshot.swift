import Foundation
import ServerControl
import ServiceCatalog
import SwiftUI

/// Last server readings kept on disk for an instant screen
struct DashboardSnapshot: Codable {
    var savedAt: Date
    /// Keyed by service id
    var services: [String: [ContainerStatus]] = [:]
    /// The rest are keyed by node id
    var disks: [String: [DiskMount]] = [:]
    var memory: [String: MemoryUsage] = [:]
    var metrics: [String: HostMetricsSnapshot] = [:]

    static func file(for deploymentID: UUID) -> URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("dashboard-snapshots", isDirectory: true)
            .appendingPathComponent("\(deploymentID.uuidString).json")
    }

    static func load(for deploymentID: UUID) -> DashboardSnapshot? {
        guard let url = file(for: deploymentID), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DashboardSnapshot.self, from: data)
    }

    func save(for deploymentID: UUID) {
        guard let url = Self.file(for: deploymentID),
              let data = try? JSONEncoder().encode(self) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    static func remove(for deploymentID: UUID) {
        guard let url = file(for: deploymentID) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

extension DashboardViewModel {
    /// Fills empty readings from the last saved snapshot
    func restoreSnapshot() {
        guard let snapshot = DashboardSnapshot.load(for: deployment.id) else { return }
        for (raw, rows) in snapshot.services where serviceStatuses[ServiceID(rawValue: raw)]?.value == nil {
            serviceStatuses[ServiceID(rawValue: raw)] = .loaded(rows)
        }
        for node in deployment.nodes {
            let key = node.id.uuidString
            let host = node.sshHost
            if hostDisk[host]?.value == nil, let disks = snapshot.disks[key] { hostDisk[host] = .loaded(disks) }
            if hostMemory[host]?.value == nil, let memory = snapshot.memory[key] { hostMemory[host] = .loaded(memory) }
            if hostMetrics[host]?.value == nil, let metrics = snapshot.metrics[key] { hostMetrics[host] = .loaded(metrics) }
        }
        if readingsDate == nil { readingsDate = snapshot.savedAt }
    }

    /// Writes what is on screen now
    func saveSnapshot() {
        var snapshot = DashboardSnapshot(savedAt: Date())
        for (id, state) in serviceStatuses {
            if let rows = state.value { snapshot.services[id.rawValue] = rows }
        }
        for node in deployment.nodes {
            let key = node.id.uuidString
            let host = node.sshHost
            snapshot.disks[key] = hostDisk[host]?.value
            snapshot.memory[key] = hostMemory[host]?.value
            snapshot.metrics[key] = hostMetrics[host]?.value
        }
        let id = deployment.id
        Task.detached(priority: .utility) { snapshot.save(for: id) }
    }

    /// Whether the readings are older than a re-entry should accept
    var readingsAreStale: Bool {
        guard let readingsDate else { return true }
        return Date().timeIntervalSince(readingsDate) > Self.freshFor
    }

    nonisolated static let freshFor: TimeInterval = 30
}

extension Loadable {
    /// Loading, unless a value is already on screen
    var refreshing: Loadable {
        value == nil ? .loading : self
    }
}

/// One screen model per server for the whole app run
@MainActor
final class DashboardModels {
    static let shared = DashboardModels()

    private var models: [UUID: DashboardViewModel] = [:]
    /// The copy the list last handed in, per server
    private var handedIn: [UUID: Deployment] = [:]
    private var recent: [UUID] = []
    private static let kept = 8

    func model(for deployment: Deployment) -> DashboardViewModel {
        touch(deployment.id)
        let isNews = handedIn[deployment.id] != deployment
        handedIn[deployment.id] = deployment
        if let model = models[deployment.id] {
            if isNews, model.deployment != deployment { refresh(model, with: deployment) }
            return model
        }
        let model = DashboardViewModel(deployment: deployment)
        model.restoreSnapshot()
        models[deployment.id] = model
        evictOld()
        return model
    }

    private func refresh(_ model: DashboardViewModel, with deployment: Deployment) {
        let old = model.deployment
        let reconnects = old.dashboardConfig != deployment.dashboardConfig
            || old.usesPasswordAuth != deployment.usesPasswordAuth
            || old.nodes.map(\.sshHost) != deployment.nodes.map(\.sshHost)
        model.applyDeployment(deployment)
        if reconnects { model.invalidateSession() }
    }

    func forget(_ deploymentID: UUID) {
        models[deploymentID] = nil
        handedIn[deploymentID] = nil
        recent.removeAll { $0 == deploymentID }
        DashboardSnapshot.remove(for: deploymentID)
    }

    private func touch(_ id: UUID) {
        recent.removeAll { $0 == id }
        recent.append(id)
    }

    private func evictOld() {
        while recent.count > Self.kept {
            let oldest = recent.removeFirst()
            models[oldest] = nil
            handedIn[oldest] = nil
        }
    }
}

/// Says how old the readings are while newer ones load
struct ReadingsAgeNote: View {
    var viewModel: DashboardViewModel

    var body: some View {
        if let date = viewModel.readingsDate, showsAge {
            Section {
                HStack(spacing: 6) {
                    if viewModel.isRefreshing { ProgressView().controlSize(.small) }
                    Text("Updated") + Text(verbatim: " ")
                        + Text(date, format: .relative(presentation: .named))
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
    }

    private var showsAge: Bool {
        viewModel.readingsAreStale && (viewModel.isRefreshing || viewModel.connectionError != nil)
    }
}
