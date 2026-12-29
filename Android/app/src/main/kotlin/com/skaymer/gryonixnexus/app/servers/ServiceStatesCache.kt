package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.ContainerStatus
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.Json
import java.io.File
import java.util.concurrent.ConcurrentHashMap

/** Last service states per server, in memory and on disk */
class ServiceStatesCache(
    private val dir: File?,
    private val now: () -> Long = System::currentTimeMillis,
) {
    private val memory = ConcurrentHashMap<String, Map<ServiceID, ServiceState>>()
    private val readAt = ConcurrentHashMap<String, Long>()

    fun states(deploymentID: String): Map<ServiceID, ServiceState> =
        memory[deploymentID] ?: load(deploymentID).also { memory[deploymentID] = it }

    fun isFresh(deploymentID: String): Boolean =
        (readAt[deploymentID] ?: return false) > now() - FRESH_MS

    fun store(deploymentID: String, states: Map<ServiceID, ServiceState>, complete: Boolean) {
        memory[deploymentID] = states
        if (!complete) return
        readAt[deploymentID] = now()
        save(deploymentID, states)
    }

    fun forget(deploymentID: String) {
        memory.remove(deploymentID)
        readAt.remove(deploymentID)
        file(deploymentID)?.delete()
    }

    private fun file(deploymentID: String): File? = dir?.let { File(it, "$deploymentID.json") }

    private fun load(deploymentID: String): Map<ServiceID, ServiceState> {
        val text = file(deploymentID)?.takeIf { it.exists() }?.runCatching { readText() }?.getOrNull()
            ?: return emptyMap()
        val rows = runCatching { Json.decodeFromString(FORMAT, text) }.getOrNull() ?: return emptyMap()
        return rows.entries.associate { (key, pairs) ->
            val containers = pairs.filter { it.size == 2 }.map { ContainerStatus(it[0], it[1]) }
            ServiceID(key) to ServiceState(containers = containers, hasAnswered = true)
        }
    }

    private fun save(deploymentID: String, states: Map<ServiceID, ServiceState>) {
        val target = file(deploymentID) ?: return
        val rows = states.filterValues { it.errorMessage == null && it.hasAnswered }
            .entries.associate { (id, state) -> id.rawValue to state.containers.map { listOf(it.name, it.status) } }
        runCatching {
            target.parentFile?.mkdirs()
            target.writeText(Json.encodeToString(FORMAT, rows))
        }
    }

    companion object {
        const val FRESH_MS = 30_000L
        private val FORMAT = MapSerializer(String.serializer(), ListSerializer(ListSerializer(String.serializer())))
    }
}
