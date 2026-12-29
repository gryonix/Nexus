import AgentControl
import Foundation
import Observation
import ServerControl
import ServiceCatalog

struct MailMigrationUnavailable: Error {}

/// What the mail migration screen shows and does
@MainActor
@Observable
final class MailMigrationModel {
    private(set) var status: MailMigrationStatus = .idle
    private(set) var isLoaded = false
    private(set) var busyText: String?
    private(set) var log: [String] = []
    private(set) var progress: MailMigrationProgress?
    private(set) var errorMessage: String?
    var passwords: [MailMigrationPassword]?
    var dkimRecords: [DKIMRecord]?
    /// The engine to move to, chosen before the migration starts
    var chosenEngine: ServiceID

    let oldEngine: ServiceID
    private let operations: () async throws -> AgentMailMigration
    private let context: () async -> AgentInstallContext
    private let adopted: (ServiceID) -> Void
    private let rolledBack: (ServiceID) -> Void

    init(oldEngine: ServiceID,
         operations: @escaping () async throws -> AgentMailMigration,
         context: @escaping () async -> AgentInstallContext,
         adopted: @escaping (ServiceID) -> Void,
         rolledBack: @escaping (ServiceID) -> Void = { _ in }) {
        self.oldEngine = oldEngine
        self.chosenEngine = AgentMailMigration.targets(from: oldEngine).first ?? .stalwart
        self.operations = operations
        self.context = context
        self.adopted = adopted
        self.rolledBack = rolledBack
    }

    var isBusy: Bool { busyText != nil }

    /// The engine the migration moves away from
    var sourceEngine: ServiceID {
        status.stage == .idle ? oldEngine : ServiceID(rawValue: status.from)
    }

    var candidates: [ServiceID] { AgentMailMigration.targets(from: oldEngine) }

    /// The engine the migration moves to
    var targetEngine: ServiceID {
        status.stage == .idle ? chosenEngine : ServiceID(rawValue: status.to)
    }

    func refresh() async {
        do {
            status = try await operations().status()
            if status.stage != .idle { chosenEngine = ServiceID(rawValue: status.to) }
            errorMessage = nil
        } catch {
            errorMessage = Self.message(for: error)
        }
        isLoaded = true
    }

    func start() async {
        await work(UIL10n.string("Installing the new server…")) { operations in
            let context = await self.context()
            let engine = self.chosenEngine
            try await operations.installTrial(of: engine, context: context) { chunk in
                Task { @MainActor in self.append(chunk) }
            }
            return try await operations.run(.start, from: self.oldEngine, to: engine,
                                            onProgress: { self.report($0) })
        }
        if status.stage != .idle, errorMessage == nil { await showPasswords() }
    }

    func copy() async {
        await work(UIL10n.string("Copying the mail…")) { operations in
            try await operations.run(.copy, from: self.sourceEngine, to: self.targetEngine,
                                     onProgress: { self.report($0) })
        }
    }

    func showPasswords() async {
        do {
            passwords = try await operations().passwords()
            status = try await operations().status()
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    func showDNS() async {
        do {
            dkimRecords = try await operations().dkimRecords(of: targetEngine)
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    func finalize() async {
        await work(UIL10n.string("Switching to the new server…")) { operations in
            try await operations.run(.finalize, from: self.sourceEngine, to: self.targetEngine,
                                     onProgress: { self.report($0) })
        }
        if status.stage == .finalized { adopted(targetEngine) }
    }

    func rollBack() async {
        await work(UIL10n.string("Going back to the old server…")) { operations in
            try await operations.run(.rollback, from: self.sourceEngine, to: self.targetEngine,
                                     onProgress: { self.report($0) })
        }
        if status.stage != .finalized, errorMessage == nil { rolledBack(targetEngine) }
    }

    func cancel() async {
        if status.stage != .idle { chosenEngine = targetEngine }
        await work(UIL10n.string("Cancelling the migration…")) { operations in
            try await operations.run(.abandon, from: self.sourceEngine, to: self.targetEngine,
                                     onProgress: { self.report($0) })
        }
    }

    private nonisolated func report(_ update: MailMigrationProgress) {
        Task { @MainActor in
            if update.mailbox.isEmpty {
                self.append(update.text)
            } else {
                self.progress = update
            }
        }
    }

    private func append(_ text: String) {
        let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        log.append(line)
        if log.count > 200 { log.removeFirst(log.count - 200) }
        busyText = line
    }

    private func work(_ title: String,
                      _ body: @escaping (AgentMailMigration) async throws -> MailMigrationStatus) async {
        guard !isBusy else { return }
        busyText = title
        errorMessage = nil
        progress = nil
        log = []
        defer {
            busyText = nil
            progress = nil
        }
        do {
            let operations = try await operations()
            status = try await body(operations)
        } catch {
            errorMessage = Self.message(for: error)
            if let operations = try? await operations(), let fresh = try? await operations.status() {
                status = fresh
            }
        }
    }

    static func message(for error: Error) -> String {
        if error is MailMigrationUnavailable {
            return UIL10n.string("This server does not support mail migration.")
        }
        if "\(error)".contains("unknown method") {
            return UIL10n.string("Update the agent on this server to use this.")
        }
        return DashboardViewModel.message(for: error)
    }
}
