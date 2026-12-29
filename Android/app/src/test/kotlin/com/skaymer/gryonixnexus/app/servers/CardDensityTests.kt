package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import com.skaymer.gryonixnexus.servercontrol.ServerCardDensity
import kotlin.test.assertEquals
import org.junit.jupiter.api.Test

class CardDensityTests {
    @Test
    fun `an unset or unknown choice draws large cards`() {
        assertEquals(CardDensity.LARGE, MetricsDisplaySettings.cardDensity(null))
        assertEquals(CardDensity.LARGE, MetricsDisplaySettings.cardDensity("columns"))
    }

    @Test
    fun `a server's own density wins over the app setting`() {
        val plain = Deployment(
            id = "orion",
            name = "orion",
            topology = Topology.SINGLE_HOST,
            entry = HostEndpoint(host = "203.0.113.5", user = "root"),
        )
        assertEquals(false, MetricsDisplaySettings.isSmall(plain, CardDensity.LARGE))
        assertEquals(true, MetricsDisplaySettings.isSmall(plain, CardDensity.SMALL))
        val small = plain.copy(cardDensity = ServerCardDensity.SMALL)
        assertEquals(true, MetricsDisplaySettings.isSmall(small, CardDensity.LARGE))
        val large = plain.copy(cardDensity = ServerCardDensity.LARGE)
        assertEquals(false, MetricsDisplaySettings.isSmall(large, CardDensity.SMALL))
    }

    /** The same words the Apple app stores */
    @Test
    fun `stored names match the other platform`() {
        assertEquals(listOf("large", "small"), CardDensity.entries.map { it.raw })
        CardDensity.entries.forEach { assertEquals(it, MetricsDisplaySettings.cardDensity(it.raw)) }
    }
}
