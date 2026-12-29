import AgentClient
import AgentControl
import Foundation
import ServerControl

extension DashboardViewModel {
    /// Changes records unasked; nil when the user must act
    func publishThroughServer(_ update: ServiceDNSPublisher.Update) async -> [String]? {
        guard deployment.usesAgent, #available(macOS 15.0, *), !update.address.isEmpty,
              let runner = try? await session(),
              let client = try? await AgentConnection.client(deployment: deployment, runner: runner) else {
            return await publishedHere(update, clearCache: nil)
        }
        var request = Gryonixnexusd_V1_PublishServiceRecordsRequest()
        request.zones = [deployment.domain] + deployment.additionalDomains
        request.names = update.add.isEmpty ? update.remove : update.add
        request.address = update.address
        request.remove = update.add.isEmpty
        do {
            var result = try await client.publishServiceRecords(request)
            if !result.hasToken_p, let token = await Self.cloudflareToken() {
                request.token = token
                result = try await client.publishServiceRecords(request)
            }
            if result.hasToken_p { return await Self.lines(of: result, removing: request.remove) }
        } catch AgentError.rpc(code: "not_found", message: _) {
            return await publishedHere(update) { _ = try? await client.clearResolverCache() }
        } catch {
            return [Self.message(for: error)]
        }
        return await publishedHere(update) { _ = try? await client.clearResolverCache() }
    }

    /// Removes a removed service's records, asking only when it cannot
    func settleRemovedDNS(_ update: ServiceDNSPublisher.Update?, operation: LongOperationState) async {
        guard let update else { return }
        guard let lines = await publishThroughServer(update) else {
            operation.dnsUpdate = update
            RunningOperationsRegistry.shared.bringUp(operation)
            return
        }
        if !lines.isEmpty { operation.notice = lines.joined(separator: "\n") }
    }

    /// This device's own token, then the server's resolver forgets
    private func publishedHere(_ update: ServiceDNSPublisher.Update,
                               clearCache: (() async -> Void)?) async -> [String]? {
        guard await ServiceDNSPublisher.hasSavedToken() else { return nil }
        let lines = await update.applyHere()
        await clearCache?()
        return lines
    }

    /// This device's Cloudflare token, the selected one first
    static func cloudflareToken() async -> String? {
        let all = DNSCredentials.shared.all.filter { $0.kind == .cloudflare }
        let selected = all.first { $0.id == DNSCredentials.shared.selectedID }
        for credential in [selected].compactMap({ $0 }) + all {
            if let token = await DNSCredentialTokenStore.load(credential), !token.isEmpty { return token }
        }
        return nil
    }

    /// One line per zone, in the app's usual words
    static func lines(of result: Gryonixnexusd_V1_PublishServiceRecordsResult, removing: Bool) async -> [String] {
        var lines: [String] = result.zones.map { zone in
            if !zone.error.isEmpty { return "\(zone.zone): \(zone.error)" }
            if zone.failed > 0 {
                return UIL10n.string("%@: %lld DNS record(s) could not be published.", zone.zone, Int64(zone.failed))
            }
            return removing
                ? UIL10n.string("%@: removed %lld DNS record(s).", zone.zone, Int64(zone.changed))
                : UIL10n.string("%@: DNS records are in place.", zone.zone)
        }
        for name in result.elsewhere {
            let found = await ServiceDNSPublisher.resolvedIPv4(name).joined(separator: ", ")
            lines.append(UIL10n.string("%@ already points at %@ and was left alone. Change it by hand if this service should answer there.",
                                       name, found))
        }
        return lines
    }
}
