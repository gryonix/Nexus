package com.skaymer.gryonixnexus.agentcontrol

import com.skaymer.gryonixnexus.agentclient.AgentClient
import com.skaymer.gryonixnexus.agentclient.AgentError

class AgentExposure(
    private val client: AgentClient,
    private val gate: AgentChannelGate? = null,
) {
    /** The requested ports that answer on the server's public address */
    suspend fun openPorts(host: String, ports: List<Int>): List<Int> = agentFailure("exposure") {
        gate.gated { client.probePublicPorts(host, ports) }.ports.filter { it.open_ }.map { it.port }
    }

    /** Caddy's local root certificate, PEM; empty when it has none */
    suspend fun localRootCA(): String = agentFailure("exposure") { gate.gated { client.getLocalRootCA() } }

    /** The shared home-sites authority; null on an older agent */
    suspend fun sharedCA(): gryonixnexusd.v1.SharedCAState? =
        try {
            gate.gated { client.getSharedCA() }
        } catch (error: AgentError.Rpc) {
            if (error.code == "not_found" || error.code == "unimplemented") null
            else agentFailure("exposure") { throw error }
        }

    suspend fun setSharedCA(rootPEM: String, intermediatePEM: String, keyPEM: String): gryonixnexusd.v1.SharedCAState =
        agentFailure("exposure") { gate.gated { client.setSharedCA(rootPEM, intermediatePEM, keyPEM) } }

    /** The server's switchable quantum-safe channels; null on an older agent */
    suspend fun postQuantum(): gryonixnexusd.v1.PostQuantumState? =
        try {
            gate.gated { client.getPostQuantum() }
        } catch (error: AgentError.Rpc) {
            if (error.code == "not_found" || error.code == "unimplemented") null
            else agentFailure("exposure") { throw error }
        }

    /** Switches one channel, "https" or "openvpn" */
    suspend fun setPostQuantum(channel: String, on: Boolean): gryonixnexusd.v1.PostQuantumState =
        agentFailure("exposure") { gate.gated { client.setPostQuantum(channel, on) } }

    /** The profile signed by the server, or null */
    suspend fun signProfile(profile: ByteArray): ByteArray? =
        agentFailure("exposure") { gate.gated { client.signProfile(profile) } }.signed.toByteArray().takeIf { it.isNotEmpty() }

    /** A DNS filter's secret DoH address, or null while off */
    suspend fun dohAddress(service: String): String? =
        agentFailure("exposure") { gate.gated { client.getDohAddress(service) } }.ifEmpty { null }

    /** App settings the server applied, by key */
    suspend fun appSettings(): Map<String, String> = agentFailure("settings") { gate.gated { client.getAppSettings() } }

    /** Module ids the server keeps on */
    suspend fun appModules(): List<String> = agentFailure("modules") { gate.gated { client.getAppModules() } }

    suspend fun setAppModules(on: List<String>): List<String> =
        agentFailure("modules") { gate.gated { client.setAppModules(on) } }

    /** Reads the service names, or names one service */
    suspend fun serviceNames(named: Pair<String, String>? = null): Map<String, String> = agentFailure("names") {
        gate.gated { if (named == null) client.getServiceNames() else client.setServiceName(named.first, named.second) }
    }

    /** The machine's sound outputs, default first */
    suspend fun audioOutputs(): List<gryonixnexusd.v1.AudioOutput> =
        agentFailure("audio") { gate.gated { client.listAudioOutputs() } }

    /** Reads .local names, or sets one for a host */
    suspend fun localAliases(host: String?, on: Boolean): Map<String, String> = agentFailure("exposure") {
        gate.gated { if (host == null) client.getLocalAliases() else client.setLocalAlias(host, on) }
    }

    /** Keeps these ports to private addresses; empty clears */
    suspend fun setHomeOnlyPorts(ports: List<Pair<String, Int>>) =
        agentFailure("exposure") { gate.gated { client.setHomeOnlyPorts(ports) } }

    suspend fun setAccess(
        service: String,
        mode: gryonixnexusd.v1.AccessMode,
        hosts: List<String>,
        ports: List<Pair<String, Int>>,
    ) = agentFailure("exposure") { gate.gated { client.setAccess(service, mode, hosts, ports) } }

    suspend fun accessReports() = agentFailure("exposure") { gate.gated { client.getAccess() } }

    /** Reads the MCP door, or sets it with a key */
    suspend fun mcpAccess(enabled: Boolean?, publicKey: String): gryonixnexusd.v1.McpAccessState = agentFailure("mcp") {
        gate.gated { if (enabled == null) client.getMcpAccess() else client.setMcpAccess(enabled, publicKey) }
    }

    /** One call to the audio hub's API; non-2xx throws */
    suspend fun odio(method: String, path: String, body: String = ""): String {
        val reply = agentFailure("audio") { gate.gated { client.odioCall(method, path, body) } }
        check(reply.status in 200..299) { reply.body.ifEmpty { "odio-api: ${reply.status}" } }
        return reply.body
    }
}
