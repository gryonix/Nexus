package com.skaymer.gryonixnexus.app.events

import com.skaymer.gryonixnexus.servercontrol.ServerHealthFacts
import com.skaymer.gryonixnexus.servercontrol.ServerProblem
import kotlinx.serialization.Serializable
import java.util.UUID

/** One thing that happened to a server */
@Serializable
data class FleetEvent(
    val id: String = UUID.randomUUID().toString(),
    /** Milliseconds since 1970 */
    val date: Long,
    val kind: Kind,
    val server: String,
    val serverID: String? = null,
    val problem: String? = null,
    val title: String? = null,
    val detail: String? = null,
) {
    @Serializable
    enum class Kind { PROBLEM_STARTED, PROBLEM_CLEARED, OPERATION_SUCCEEDED, OPERATION_FAILED, NOTIFICATION }

    val serverProblem: ServerProblem? get() = ServerProblem.entries.firstOrNull { it.name == problem }
}

/** Turns changes in server health into events */
object FleetEventDetector {
    /** Events since the baseline, and the baseline to keep */
    fun changes(
        baseline: Map<String, Set<ServerProblem>>,
        facts: List<ServerHealthFacts>,
        names: Map<String, String>,
        date: Long,
    ): Pair<List<FleetEvent>, Map<String, Set<ServerProblem>>> {
        val events = mutableListOf<FleetEvent>()
        val next = baseline.toMutableMap()
        facts.forEach { fact ->
            val now = fact.problems
            val before = baseline[fact.id]
            next[fact.id] = now
            if (before == null) return@forEach
            ServerProblem.entries.filter { (it in now) != (it in before) }.forEach { problem ->
                val kind = if (problem in now) FleetEvent.Kind.PROBLEM_STARTED else FleetEvent.Kind.PROBLEM_CLEARED
                events += FleetEvent(date = date, kind = kind, server = names[fact.id].orEmpty(),
                    serverID = fact.id, problem = problem.name)
            }
        }
        return events to next
    }

    /** Newest first, at most a month and a cap */
    fun pruned(events: List<FleetEvent>, now: Long, keepDays: Int = 30, cap: Int = 500): List<FleetEvent> {
        val oldest = now - keepDays * 86_400_000L
        return events.filter { it.date >= oldest }.sortedByDescending { it.date }.take(cap)
    }
}
