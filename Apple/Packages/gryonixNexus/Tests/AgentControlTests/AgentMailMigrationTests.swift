import AgentClient
import Foundation
import ServerControl
import ServiceCatalog
import SwiftProtobuf
import XCTest
@testable import AgentControl

private struct MigrationTransport: AgentTransport {
    var onUnary: @Sendable (String, Data) async throws -> Data = { _, _ in Data() }
    var onStream: @Sendable (String, Data) -> AsyncThrowingStream<Data, Error> = { _, _ in
        AsyncThrowingStream { $0.finish() }
    }

    func unary(path: String, request: Data) async throws -> Data { try await onUnary(path, request) }

    func serverStream(path: String, request: Data) -> AsyncThrowingStream<Data, Error> {
        onStream(path, request)
    }
}

private func state(_ stage: Gryonixnexusd_V1_MailMigrationStage, verified: Bool = true,
                   seen: Bool = false) -> Gryonixnexusd_V1_MailMigrationState {
    var state = Gryonixnexusd_V1_MailMigrationState()
    state.stage = stage
    state.fromServiceID = "mailcow"
    state.toServiceID = "stalwart"
    state.passwordsSeen = seen
    state.canRollBack = stage == .finalized
    var mailbox = Gryonixnexusd_V1_MailMigrationMailbox()
    mailbox.address = "a@example.com"
    mailbox.sourceMessages = 5
    mailbox.copiedMessages = verified ? 5 : 3
    mailbox.verified = verified
    state.mailboxes = [mailbox]
    return state
}

private func event(_ phase: Gryonixnexusd_V1_ServiceOperationPhase, text: String = "", mailbox: String = "",
                   done: UInt64 = 0, total: UInt64 = 0,
                   state: Gryonixnexusd_V1_MailMigrationState? = nil) -> Data {
    var event = Gryonixnexusd_V1_MailMigrationEvent()
    event.phase = phase
    event.text = text
    event.mailbox = mailbox
    event.done = done
    event.total = total
    if let state { event.state = state }
    return (try? event.serializedBytes()) ?? Data()
}

final class AgentMailMigrationTests: XCTestCase {
    func testAnIdleHostHasNothingToPress() {
        let status = MailMigrationStatus(agent: Gryonixnexusd_V1_MailMigrationState())
        XCTAssertEqual(status.stage, .idle)
        XCTAssertFalse(status.canCopy)
        XCTAssertFalse(status.canFinalize)
        XCTAssertFalse(status.canAbandon)
    }

    func testFinishNeedsAVerifiedCopyAndSeenPasswords() {
        XCTAssertFalse(MailMigrationStatus(agent: state(.started, seen: true)).canFinalize)
        XCTAssertFalse(MailMigrationStatus(agent: state(.copied, seen: false)).canFinalize)
        XCTAssertTrue(MailMigrationStatus(agent: state(.copied, seen: true)).canFinalize)
        XCTAssertFalse(MailMigrationStatus(agent: state(.finalized, seen: true)).canFinalize)
    }

    func testAFinalizedMigrationCanRollBackButNotBeCancelled() {
        let status = MailMigrationStatus(agent: state(.finalized, seen: true))
        XCTAssertTrue(status.canRollBack)
        XCTAssertFalse(status.canAbandon)
        XCTAssertFalse(status.canCopy)
    }

    func testTheMailboxesCarryTheirCounts() throws {
        let status = MailMigrationStatus(agent: state(.started, verified: false))
        let mailbox = try XCTUnwrap(status.mailboxes.first)
        XCTAssertEqual(mailbox.sourceMessages, 5)
        XCTAssertEqual(mailbox.copiedMessages, 3)
        XCTAssertFalse(status.allVerified)
        XCTAssertTrue(MailMigrationStatus(agent: state(.copied)).allVerified)
    }

    func testTheEnginesMailCanMoveBetween() {
        XCTAssertEqual(Set(AgentMailMigration.engines), [.mailcow, .mailu, .dockerMailserver, .stalwart])
        XCTAssertEqual(AgentMailMigration.adminEngine, .stalwart)
        for old in AgentMailMigration.engines {
            let targets = AgentMailMigration.targets(from: old)
            XCTAssertFalse(targets.contains(old))
            XCTAssertEqual(Set(targets), Set(AgentMailMigration.engines).subtracting([old]))
        }
    }

    func testARunSendsTheStepAndReportsProgressAndTheFinalState() async throws {
        let sent = LockedRequest()
        let frames = [
            event(.started),
            event(.progress, text: "copying a@example.com (1 of 1)"),
            event(.progress, mailbox: "a@example.com", done: 3, total: 5),
            event(.completed, state: state(.copied))
        ]
        let migration = AgentMailMigration(client: AgentClient(transport: MigrationTransport(onStream: { path, request in
            sent.set(path: path, request: request)
            return AsyncThrowingStream { continuation in
                frames.forEach { continuation.yield($0) }
                continuation.finish()
            }
        })))
        let updates = LockedUpdates()
        let status = try await migration.run(.copy, from: .mailcow, to: .stalwart) { updates.add($0) }

        XCTAssertEqual(sent.path, "/gryonixnexusd.v1.MailMigration/RunMailMigration")
        let request = try Gryonixnexusd_V1_RunMailMigrationRequest(serializedBytes: sent.request)
        XCTAssertEqual(request.step, .copy)
        XCTAssertEqual(request.fromServiceID, "mailcow")
        XCTAssertEqual(request.toServiceID, "stalwart")
        XCTAssertEqual(status.stage, .copied)
        XCTAssertEqual(updates.all.count, 2)
        XCTAssertEqual(updates.all.last?.done, 3)
        XCTAssertEqual(updates.all.last?.total, 5)
    }

    func testTheNewPasswordsComeBackAsRows() async throws {
        var reply = Gryonixnexusd_V1_MailMigrationPasswords()
        var one = Gryonixnexusd_V1_MailMigrationPassword()
        one.address = "a@example.com"
        one.password = "abcd-efgh"
        reply.passwords = [one]
        let data = try reply.serializedBytes() as Data
        let migration = AgentMailMigration(client: AgentClient(transport: MigrationTransport(onUnary: { path, _ in
            XCTAssertEqual(path, "/gryonixnexusd.v1.MailMigration/TakeMailMigrationPasswords")
            return data
        })))
        let rows = try await migration.passwords()
        XCTAssertEqual(rows, [MailMigrationPassword(address: "a@example.com", password: "abcd-efgh")])
    }

    func testTheEnginesAdminLoginComesBackWithItsServiceID() async throws {
        var reply = Gryonixnexusd_V1_MailEngineAdmin()
        reply.serviceID = "stalwart"
        reply.username = "admin@example.com"
        reply.password = "s3cret"
        let data = try reply.serializedBytes() as Data
        let migration = AgentMailMigration(client: AgentClient(transport: MigrationTransport(onUnary: { path, request in
            XCTAssertEqual(path, "/gryonixnexusd.v1.MailMigration/GetMailEngineAdmin")
            let asked = try Gryonixnexusd_V1_GetMailEngineAdminRequest(serializedBytes: request)
            XCTAssertEqual(asked.serviceID, "stalwart")
            return data
        })))
        let login = try await migration.engineAdmin()
        XCTAssertEqual(login, MailEngineAdminLogin(username: "admin@example.com", password: "s3cret"))
    }

    func testARefusalSurfacesTheAgentsOwnWords() async throws {
        let migration = AgentMailMigration(client: AgentClient(transport: MigrationTransport(onStream: { _, _ in
            AsyncThrowingStream { $0.finish(throwing: AgentError.rpc(code: "failed_precondition",
                                                                     message: "copy the mail and check it before finalizing")) }
        })))
        do {
            _ = try await migration.run(.finalize, from: .mailcow, to: .stalwart) { _ in }
            XCTFail("expected a refusal")
        } catch let error as ServerControlError {
            guard case .commandFailed(_, _, let stderr) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(stderr.contains("copy the mail"))
        }
    }
}

private final class LockedRequest: @unchecked Sendable {
    private let lock = NSLock()
    private var storedPath = ""
    private var storedRequest = Data()

    func set(path: String, request: Data) {
        lock.lock(); defer { lock.unlock() }
        storedPath = path
        storedRequest = request
    }

    var path: String { lock.lock(); defer { lock.unlock() }; return storedPath }
    var request: Data { lock.lock(); defer { lock.unlock() }; return storedRequest }
}

private final class LockedUpdates: @unchecked Sendable {
    private let lock = NSLock()
    private var updates: [MailMigrationProgress] = []

    func add(_ update: MailMigrationProgress) {
        lock.lock(); defer { lock.unlock() }
        updates.append(update)
    }

    var all: [MailMigrationProgress] { lock.lock(); defer { lock.unlock() }; return updates }
}
