package com.skaymer.gryonixnexus.app.events

import com.skaymer.gryonixnexus.servercontrol.ServerHealthFacts
import com.skaymer.gryonixnexus.servercontrol.ServerProblem
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.io.File

/** The events kept on this device */
class FleetEventLog(private val file: File?) {
    @Serializable
    private data class Saved(
        val events: List<FleetEvent> = emptyList(),
        val baseline: Map<String, List<String>> = emptyMap(),
        val seenUpTo: Long = 0,
        val notificationIDs: List<String> = emptyList(),
    )

    private val _events = MutableStateFlow<List<FleetEvent>>(emptyList())
    val events: StateFlow<List<FleetEvent>> = _events.asStateFlow()
    private val _seenUpTo = MutableStateFlow(0L)
    val seenUpTo: StateFlow<Long> = _seenUpTo.asStateFlow()
    private var baseline: Map<String, Set<ServerProblem>> = emptyMap()
    private var notificationIDs: List<String> = emptyList()

    init { load() }

    fun unseenCount(events: List<FleetEvent>, seenUpTo: Long): Int = events.count { it.date > seenUpTo }

    /** Notes health changes since the last look */
    @Synchronized
    fun observe(facts: List<ServerHealthFacts>, names: Map<String, String>, now: Long = System.currentTimeMillis()) {
        val (found, next) = FleetEventDetector.changes(baseline, facts, names, now)
        if (found.isEmpty() && next == baseline) return
        baseline = next
        append(found, now)
    }

    @Synchronized
    fun recordOperation(title: String, server: String, serverID: String?, error: String?,
                        now: Long = System.currentTimeMillis()) {
        if (title.isEmpty()) return
        val kind = if (error == null) FleetEvent.Kind.OPERATION_SUCCEEDED else FleetEvent.Kind.OPERATION_FAILED
        append(listOf(FleetEvent(date = now, kind = kind, server = server, serverID = serverID, title = title,
            detail = error)), now)
    }

    /** A received notification, once per identifier */
    @Synchronized
    fun recordNotification(id: String, title: String, body: String, serverID: String?, server: String,
                           date: Long = System.currentTimeMillis()) {
        if (id in notificationIDs || title.isEmpty()) return
        notificationIDs = (notificationIDs + id).takeLast(200)
        append(listOf(FleetEvent(date = date, kind = FleetEvent.Kind.NOTIFICATION, server = server,
            serverID = serverID, title = title, detail = body.ifEmpty { null })), System.currentTimeMillis())
    }

    @Synchronized
    fun markSeen(now: Long = System.currentTimeMillis()) {
        if (_seenUpTo.value >= now) return
        _seenUpTo.value = now
        save()
    }

    @Synchronized
    internal fun append(new: List<FleetEvent>, now: Long) {
        _events.value = FleetEventDetector.pruned(_events.value + new, now)
        save()
    }

    private fun load() {
        val text = file?.takeIf { it.exists() }?.let { runCatching { it.readText() }.getOrNull() } ?: return
        val saved = runCatching { json.decodeFromString(Saved.serializer(), text) }.getOrNull() ?: return
        _events.value = saved.events
        _seenUpTo.value = saved.seenUpTo
        notificationIDs = saved.notificationIDs
        baseline = saved.baseline.mapValues { (_, names) ->
            names.mapNotNull { name -> ServerProblem.entries.firstOrNull { it.name == name } }.toSet()
        }
    }

    private fun save() {
        val target = file ?: return
        val saved = Saved(_events.value, baseline.mapValues { (_, set) -> set.map { it.name }.sorted() },
            _seenUpTo.value, notificationIDs)
        runCatching {
            target.parentFile?.mkdirs()
            val temporary = File(target.path + ".tmp")
            temporary.writeText(json.encodeToString(Saved.serializer(), saved))
            temporary.renameTo(target)
        }
    }

    private companion object {
        val json = Json { ignoreUnknownKeys = true }
    }
}
