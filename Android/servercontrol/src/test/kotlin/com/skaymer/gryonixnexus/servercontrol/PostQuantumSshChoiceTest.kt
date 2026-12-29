package com.skaymer.gryonixnexus.servercontrol

import com.skaymer.gryonixnexus.catalog.Topology
import java.io.File
import java.nio.file.Files
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class PostQuantumSshChoiceTest {
    @AfterTest
    fun reset() = SshQuantumChoices.adopt(emptyList())

    private fun server(host: String, quantum: Boolean?) = Deployment(
        id = "55555555-0000-0000-0000-000000000001",
        name = host,
        topology = Topology.SINGLE_HOST,
        domain = "",
        entry = HostEndpoint(host = host, user = "admin"),
        postQuantumSsh = quantum,
    )

    @Test
    fun `a server with no choice is on`() {
        assertTrue(server("a.example", null).isPostQuantumSshOn)
        assertFalse(server("a.example", false).isPostQuantumSshOn)
    }

    @Test
    fun `the choice survives a save and a load`() {
        val dir = Files.createTempDirectory("pq").toFile()
        val store = FileDeploymentStore(File(dir, "deployments.json"))
        store.save(listOf(server("Off.Example", false)))
        assertEquals(listOf(false), store.load().map { it.postQuantumSsh })
        assertFalse(SshQuantumChoices.isEnabled("off.example"))
    }

    @Test
    fun `an older file without the key loads as on`() {
        val text = DeploymentListCodec.encode(listOf(server("a.example", null)))
        assertFalse(text.contains("postQuantumSsh"))
        assertTrue(DeploymentListCodec.decode(text).all { it.isPostQuantumSshOn })
    }

    @Test
    fun `a load follows the saved list`() {
        val dir = Files.createTempDirectory("pq").toFile()
        val store = FileDeploymentStore(File(dir, "deployments.json"))
        store.save(listOf(server("a.example", false)))
        SshQuantumChoices.setEnabled(false, listOf("stray"))
        store.load()
        assertTrue(SshQuantumChoices.isEnabled("stray"))
        assertFalse(SshQuantumChoices.isEnabled("a.example"))
        store.save(listOf(server("a.example", true)))
        assertTrue(SshQuantumChoices.isEnabled("a.example"))
    }

    @Test
    fun `every address the app dials is covered`() {
        val names = server("relay.example", false).copy(homeWGAddress = "10.8.0.2").sshHostNames
        assertTrue(names.containsAll(listOf("relay.example", "10.8.0.2")))
    }
}
