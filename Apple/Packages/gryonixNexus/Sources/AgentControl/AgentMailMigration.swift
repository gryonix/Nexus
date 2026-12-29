import AgentClient
import Foundation
import ServerControl
import ServiceCatalog

/// Where a mail migration stands
public enum MailMigrationStage: Sendable, Equatable {
    case idle
    case started
    case copied
    case finalized
}

public struct MailMigrationMailbox: Sendable, Equatable, Identifiable {
    public let address: String
    public let sourceMessages: UInt64
    public let copiedMessages: UInt64
    public let verified: Bool
    public let detail: String

    public var id: String { address }
}

public struct MailEngineAdminLogin: Sendable, Equatable {
    public let username: String
    public let password: String
}

public struct MailMigrationPassword: Sendable, Equatable, Identifiable {
    public let address: String
    public let password: String

    public var id: String { address }
}

public struct MailMigrationStatus: Sendable, Equatable {
    public let stage: MailMigrationStage
    public let from: String
    public let to: String
    public let mailboxes: [MailMigrationMailbox]
    public let passwordsSeen: Bool
    public let canRollBack: Bool

    public static let idle = MailMigrationStatus(stage: .idle, from: "", to: "", mailboxes: [],
                                                 passwordsSeen: false, canRollBack: false)

    public init(stage: MailMigrationStage, from: String, to: String, mailboxes: [MailMigrationMailbox],
                passwordsSeen: Bool, canRollBack: Bool) {
        self.stage = stage
        self.from = from
        self.to = to
        self.mailboxes = mailboxes
        self.passwordsSeen = passwordsSeen
        self.canRollBack = canRollBack
    }

    /// Every mailbox matches the old engine
    public var allVerified: Bool { !mailboxes.isEmpty && mailboxes.allSatisfy(\.verified) }

    public var canCopy: Bool { stage == .started || stage == .copied }
    public var canFinalize: Bool { stage == .copied && passwordsSeen }
    public var canAbandon: Bool { stage == .started || stage == .copied }
}

public enum MailMigrationStep: Sendable {
    case start, copy, finalize, rollback, abandon

    var wire: Gryonixnexusd_V1_MailMigrationStep {
        switch self {
        case .start: return .start
        case .copy: return .copy
        case .finalize: return .finalize
        case .rollback: return .rollback
        case .abandon: return .abandon
        }
    }
}

/// A line the migration reports while it works
public struct MailMigrationProgress: Sendable, Equatable {
    public let text: String
    public let mailbox: String
    public let done: UInt64
    public let total: UInt64
}

public struct AgentMailMigration: Sendable {
    public static let engines: [ServiceID] = [.mailcow, .mailu, .dockerMailserver, .stalwart]
    /// The engine whose web admin login the agent keeps
    public static let adminEngine: ServiceID = .stalwart

    /// The engines mail can be moved to from this one
    public static func targets(from old: ServiceID) -> [ServiceID] {
        engines.filter { $0 != old }
    }

    private let client: AgentClient
    private let gate: AgentChannelGate?

    public init(client: AgentClient, gate: AgentChannelGate? = nil) {
        self.client = client
        self.gate = gate
    }

    public func status() async throws -> MailMigrationStatus {
        let state = try await slot { try await client.mailMigration() }
        return MailMigrationStatus(agent: state)
    }

    /// The login of the engine's own web admin
    public func engineAdmin(of service: ServiceID = AgentMailMigration.adminEngine) async throws -> MailEngineAdminLogin {
        let answer = try await slot { try await client.mailEngineAdmin(serviceID: service.rawValue) }
        return MailEngineAdminLogin(username: answer.username, password: answer.password)
    }

    /// The passwords of the new mailboxes
    public func passwords() async throws -> [MailMigrationPassword] {
        try await slot { try await client.takeMailMigrationPasswords() }
            .map { MailMigrationPassword(address: $0.address, password: $0.password) }
    }

    public func dkimRecords(of engine: ServiceID) async throws -> [DKIMRecord] {
        try await AgentDkimOperations(client: client, gate: gate).fetchRecords(of: engine.rawValue)
    }

    @discardableResult
    public func run(_ step: MailMigrationStep, from: ServiceID, to: ServiceID,
                    onProgress: @escaping @Sendable (MailMigrationProgress) -> Void) async throws -> MailMigrationStatus {
        let client = self.client
        var finished: MailMigrationStatus?
        do {
            for try await event in client.runMailMigration(step: step.wire, from: from.rawValue, to: to.rawValue) {
                switch event.phase {
                case .progress:
                    onProgress(MailMigrationProgress(text: event.text, mailbox: event.mailbox,
                                                     done: event.done, total: event.total))
                case .completed:
                    finished = MailMigrationStatus(agent: event.state)
                case .started, .unspecified, .UNRECOGNIZED:
                    break
                }
            }
        } catch let error as AgentError {
            guard case .rpc(_, let message) = error, !message.isEmpty else { throw error }
            throw ServerControlError.commandFailed(command: "mail migration", exitCode: nil, stderr: message)
        }
        if let finished { return finished }
        return try await status()
    }

    public func installTrial(of engine: ServiceID, context: AgentInstallContext,
                             onChunk: @escaping @Sendable (String) -> Void) async throws {
        var trial = context
        trial.staging = true
        try await AgentInstallOperations(client: client, gate: gate)
            .install(engine, context: trial, onChunk: onChunk)
    }

    private func slot<T: Sendable>(_ body: @Sendable () async throws -> T) async throws -> T {
        do {
            guard let gate else { return try await body() }
            return try await gate.withSlot(body)
        } catch let error as AgentError {
            guard case .rpc(_, let message) = error, !message.isEmpty else { throw error }
            throw ServerControlError.commandFailed(command: "mail migration", exitCode: nil, stderr: message)
        }
    }
}

extension MailMigrationStatus {
    init(agent state: Gryonixnexusd_V1_MailMigrationState) {
        let stage: MailMigrationStage
        switch state.stage {
        case .started: stage = .started
        case .copied: stage = .copied
        case .finalized: stage = .finalized
        case .idle, .unspecified, .UNRECOGNIZED: stage = .idle
        }
        self.init(stage: stage, from: state.fromServiceID, to: state.toServiceID,
                  mailboxes: state.mailboxes.map {
                      MailMigrationMailbox(address: $0.address, sourceMessages: $0.sourceMessages,
                                           copiedMessages: $0.copiedMessages, verified: $0.verified,
                                           detail: $0.detail)
                  },
                  passwordsSeen: state.passwordsSeen, canRollBack: state.canRollBack)
    }
}
