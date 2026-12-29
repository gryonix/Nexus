package com.skaymer.gryonixnexus.catalog

import com.skaymer.gryonixnexus.catalog.services.StalwartService
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class StalwartServiceTest {
    private val context = ServiceContext(domain = "example.com", sshUser = "admin")
    private val service = StalwartService()

    @Test
    fun `the mail host is mail dot the domain`() {
        assertEquals("mail.example.com", service.requiredHostname("example.com"))
        assertEquals("mail.example.com", service.webIngress(context)?.hostname)
        assertEquals(8105, service.webIngress(context)?.upstreamPort)
    }

    @Test
    fun `the agent writes the compose file not a script`() {
        assertNull(service.composeFile(context))
        val compose = StalwartService.composeContents(context)
        assertTrue(compose.contains("image: stalwartlabs/stalwart:v1.2.4"))
        assertTrue(compose.contains("      - \"587:587\"\n"))
        assertTrue(compose.contains("      - \"127.0.0.1:8105:8080\"\n"))
        assertTrue(compose.endsWith("/var/lib/stalwart\n"))
    }

    @Test
    fun `only the mail ports are open`() {
        assertEquals(listOf(25, 465, 587, 993, 4190), service.firewallPorts(context).map { it.port })
    }

    @Test
    fun `the setup script never stops the other services`() {
        val steps = service.setupSteps(context)
        assertEquals(1, steps.size)
        assertFalse(steps[0].contains("fail "))
        assertFalse(steps[0].contains("exit"))
    }

    @Test
    fun `the report reads the administrator from the saved login`() {
        val report = service.reportSteps(context).single()
        assertTrue(report.contains("sed -n 1p /opt/stalwart/.admin"))
        assertTrue(report.contains("sed -n 2p /opt/stalwart/.admin"))
    }
}
