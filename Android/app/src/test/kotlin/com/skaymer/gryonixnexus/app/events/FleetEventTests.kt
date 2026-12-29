package com.skaymer.gryonixnexus.app.events

import com.skaymer.gryonixnexus.servercontrol.ServerHealthFacts
import com.skaymer.gryonixnexus.servercontrol.ServerProblem
import org.junit.jupiter.api.Test
import java.io.File
import java.nio.file.Files
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class FleetEventTests {
    private val now = 1_800_000_000_000L

    @Test
    fun firstSightOnlySetsTheBaseline() {
        val (events, baseline) = FleetEventDetector.changes(emptyMap(), listOf(ServerHealthFacts("S", unreachable = true)),
            mapOf("S" to "Orion"), now)
        assertTrue(events.isEmpty())
        assertEquals(setOf(ServerProblem.UNREACHABLE), baseline["S"])
    }

    @Test
    fun startAndClearAreReported() {
        val (started, next) = FleetEventDetector.changes(mapOf("S" to emptySet()),
            listOf(ServerHealthFacts("S", servicesDown = 2)), mapOf("S" to "Orion"), now)
        assertEquals(listOf(FleetEvent.Kind.PROBLEM_STARTED), started.map { it.kind })
        assertEquals(ServerProblem.SERVICE_DOWN, started.first().serverProblem)
        assertEquals("Orion", started.first().server)
        val (cleared, _) = FleetEventDetector.changes(next, listOf(ServerHealthFacts("S", servicesDown = 0)), emptyMap(), now)
        assertEquals(listOf(FleetEvent.Kind.PROBLEM_CLEARED), cleared.map { it.kind })
    }

    @Test
    fun pruneDropsOldAndKeepsNewestFirst() {
        val old = FleetEvent(date = now - 31 * 86_400_000L, kind = FleetEvent.Kind.NOTIFICATION, server = "")
        val earlier = FleetEvent(date = now - 60_000, kind = FleetEvent.Kind.NOTIFICATION, server = "")
        val latest = FleetEvent(date = now, kind = FleetEvent.Kind.NOTIFICATION, server = "")
        assertEquals(listOf(latest, earlier), FleetEventDetector.pruned(listOf(old, earlier, latest), now))
        assertEquals(listOf(latest), FleetEventDetector.pruned(listOf(earlier, latest), now, cap = 1))
    }

    @Test
    fun logSurvivesReloadAndCountsUnseen() {
        val file = File(Files.createTempDirectory("events").toFile(), "events.json")
        val log = FleetEventLog(file)
        log.observe(listOf(ServerHealthFacts("S")), emptyMap(), now)
        log.observe(listOf(ServerHealthFacts("S", unreachable = true)), emptyMap(), now)
        log.recordNotification("n1", "Backup failed", "", null, "", now)
        log.recordNotification("n1", "Backup failed", "", null, "", now)
        assertEquals(2, log.events.value.size)
        assertEquals(2, log.unseenCount(log.events.value, log.seenUpTo.value))
        log.markSeen(now)
        val reloaded = FleetEventLog(file)
        assertEquals(2, reloaded.events.value.size)
        assertEquals(0, reloaded.unseenCount(reloaded.events.value, reloaded.seenUpTo.value))
        reloaded.observe(listOf(ServerHealthFacts("S", unreachable = true)), emptyMap(), now)
        assertEquals(2, reloaded.events.value.size)
    }
}
