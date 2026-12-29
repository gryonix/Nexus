#if os(macOS)
@preconcurrency import NetworkExtension
import os
import VPNProfile

/// Sends this Mac's DNS to the server over HTTPS
final class DNSProxyProvider: NEDNSProxyProvider, @unchecked Sendable {
    private var resolver: DoHResolver?
    private static let log = Logger(subsystem: "com.skaymer.gryonixnexus", category: "dns-proxy")

    override func startProxy(options: [String: Any]? = nil, completionHandler: @escaping (Error?) -> Void) {
        let manager = NEDNSProxyManager.shared()
        manager.loadFromPreferences { error in
            let configuration = manager.providerProtocol?.providerConfiguration
            guard error == nil, let text = configuration?[DNSProxyKeys.dohURL] as? String,
                  let url = URL(string: text) else {
                Self.log.error("dns-proxy: no server address in the configuration")
                completionHandler(NSError(domain: "gryonixNexus.dnsProxy", code: 1))
                return
            }
            self.resolver = DoHResolver(url: url)
            Self.log.notice("dns-proxy: started")
            completionHandler(nil)
        }
    }

    override func stopProxy(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        resolver = nil
        completionHandler()
    }

    override func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool {
        guard let resolver else { return false }
        if let udp = flow as? NEAppProxyUDPFlow {
            DNSDatagramRelay(flow: udp, resolver: resolver).start()
            return true
        }
        if let tcp = flow as? NEAppProxyTCPFlow {
            DNSStreamRelay(flow: tcp, resolver: resolver).start()
            return true
        }
        return false
    }
}

/// Answers one UDP flow's queries until it closes
private final class DNSDatagramRelay: @unchecked Sendable {
    private let flow: NEAppProxyUDPFlow
    private let resolver: DoHResolver

    init(flow: NEAppProxyUDPFlow, resolver: DoHResolver) {
        self.flow = flow
        self.resolver = resolver
    }

    func start() {
        flow.open(withLocalEndpoint: nil) { error in
            if error == nil { self.read() }
        }
    }

    private func read() {
        flow.readDatagrams { datagrams, endpoints, error in
            guard error == nil, let datagrams, let endpoints, !datagrams.isEmpty else {
                self.flow.closeReadWithError(nil)
                self.flow.closeWriteWithError(nil)
                return
            }
            for (query, endpoint) in zip(datagrams, endpoints) { self.answer(query, to: endpoint) }
            self.read()
        }
    }

    private func answer(_ query: Data, to endpoint: NWEndpoint) {
        let host = endpoint as? NWHostEndpoint
        Task {
            guard let reply = await resolver.resolve(query, fallbackHost: host?.hostname, port: host?.port) else { return }
            flow.writeDatagrams([reply], sentBy: [endpoint]) { _ in }
        }
    }
}

/// Answers one TCP flow's length-prefixed queries
private final class DNSStreamRelay: @unchecked Sendable {
    private let flow: NEAppProxyTCPFlow
    private let resolver: DoHResolver
    private var buffer = Data()

    init(flow: NEAppProxyTCPFlow, resolver: DoHResolver) {
        self.flow = flow
        self.resolver = resolver
    }

    func start() {
        flow.open(withLocalEndpoint: nil) { error in
            if error == nil { self.read() }
        }
    }

    private func read() {
        flow.readData { data, error in
            guard error == nil, let data, !data.isEmpty else {
                self.flow.closeReadWithError(nil)
                self.flow.closeWriteWithError(nil)
                return
            }
            self.buffer.append(data)
            for query in DNSStreamFraming.split(&self.buffer) { self.answer(query) }
            self.read()
        }
    }

    private func answer(_ query: Data) {
        let host = flow.remoteEndpoint as? NWHostEndpoint
        Task {
            guard let reply = await resolver.resolve(query, fallbackHost: host?.hostname, port: host?.port) else { return }
            flow.write(DNSStreamFraming.frame(reply)) { _ in }
        }
    }
}
#endif
