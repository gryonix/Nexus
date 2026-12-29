#if os(macOS)
import Foundation
import Network

/// Asks the server over HTTPS, else the original DNS
final class DoHResolver: Sendable {
    private let url: URL
    private let session: URLSession

    init(url: URL) {
        self.url = url
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 4
        configuration.urlCache = nil
        session = URLSession(configuration: configuration)
    }

    func resolve(_ query: Data, fallbackHost: String?, port: String?) async -> Data? {
        if let reply = await overHTTPS(query) { return reply }
        guard let fallbackHost, let port else { return nil }
        return await PlainDNS.ask(query, host: fallbackHost, port: port)
    }

    private func overHTTPS(_ query: Data) async -> Data? {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/dns-message", forHTTPHeaderField: "Content-Type")
        request.setValue("application/dns-message", forHTTPHeaderField: "Accept")
        request.httpBody = query
        guard let (data, response) = try? await session.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200, data.count >= 12 else { return nil }
        return data
    }
}

/// One query over plain UDP
enum PlainDNS {
    private static let timeout: TimeInterval = 3

    static func ask(_ query: Data, host: String, port: String) async -> Data? {
        guard let port = NWEndpoint.Port(port) else { return nil }
        let connection = NWConnection(host: NWEndpoint.Host(host), port: port, using: .udp)
        return await withCheckedContinuation { done in
            let once = OnceReply(done, connection: connection)
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    connection.send(content: query, completion: .contentProcessed { _ in })
                    connection.receiveMessage { data, _, _, _ in once.resume(data) }
                case .failed, .cancelled:
                    once.resume(nil)
                default:
                    break
                }
            }
            connection.start(queue: .global())
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { once.resume(nil) }
        }
    }
}

/// Resumes once and closes the connection
private final class OnceReply: @unchecked Sendable {
    private var continuation: CheckedContinuation<Data?, Never>?
    private let connection: NWConnection
    private let lock = NSLock()

    init(_ continuation: CheckedContinuation<Data?, Never>, connection: NWConnection) {
        self.continuation = continuation
        self.connection = connection
    }

    func resume(_ value: Data?) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        guard let pending else { return }
        connection.cancel()
        pending.resume(returning: value)
    }
}
#endif
