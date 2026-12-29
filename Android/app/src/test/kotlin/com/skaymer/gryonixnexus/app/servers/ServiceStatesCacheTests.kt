package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.ContainerStatus
import java.nio.file.Files
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ServiceStatesCacheTests {
    private val nextcloud = ServiceID("nextcloud")
    private val answered = mapOf(
        nextcloud to ServiceState(containers = listOf(ContainerStatus("nextcloud-app", "Up 3 hours")), hasAnswered = true),
    )

    @Test
    fun aCompleteReadSurvivesAColdStart() {
        val dir = Files.createTempDirectory("states").toFile()
        ServiceStatesCache(dir).store("server-a", answered, complete = true)
        val reopened = ServiceStatesCache(dir)
        assertEquals("Up 3 hours", reopened.states("server-a")[nextcloud]?.containers?.single()?.status)
        assertFalse(reopened.isFresh("server-a"), "a read from an earlier run is shown but read again")
    }

    @Test
    fun freshnessLastsThirtySeconds() {
        var clock = 1_000_000L
        val cache = ServiceStatesCache(null) { clock }
        cache.store("server-a", answered, complete = true)
        assertTrue(cache.isFresh("server-a"))
        clock += ServiceStatesCache.FRESH_MS + 1
        assertFalse(cache.isFresh("server-a"))
    }

    @Test
    fun serversDoNotShareStates() {
        val cache = ServiceStatesCache(null)
        cache.store("server-a", answered, complete = true)
        assertTrue(cache.states("server-b").isEmpty())
    }

    @Test
    fun aPartialReadIsNotFresh() {
        val cache = ServiceStatesCache(null)
        cache.store("server-a", answered, complete = false)
        assertFalse(cache.isFresh("server-a"))
    }
}
