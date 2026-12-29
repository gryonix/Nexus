package com.skaymer.gryonixnexus.app.access

import com.skaymer.gryonixnexus.app.secrets.InMemorySecretStore
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.Topology
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.HostEndpoint
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test

class PasswordVaultEntryTests {
    private val server = Deployment(
        id = "S-1", name = "middle", topology = Topology.SINGLE_HOST, domain = "example.test",
        entry = HostEndpoint(host = "203.0.113.40", user = "root"),
    )

    @Test
    fun `a single host files service users under single`() {
        assertEquals("single", PasswordVaultEntry.hostKey(server, ServiceID.DOCKER_MAILSERVER))
    }

    @Test
    fun `a service user entry is host pipe title`() {
        val entry = PasswordVaultEntry.serviceUser("single", "Nextcloud", " ann ", "pw", 5, "dev")
        assertEquals("single|Nextcloud: ann", entry.id)
        assertEquals("Nextcloud: ann", entry.title)
        assertEquals("ann", entry.login)
        assertEquals("single", entry.host)
        assertEquals("dev", entry.updated_by)
    }

    @Test
    fun `a mailbox entry keeps the Mailbox title and lowercases the login`() {
        val entry = PasswordVaultEntry.mailbox("vps", " Ann@Example.test ", "pw", 5, "dev")
        assertEquals("vps|Mailbox: ann@example.test", entry.id)
        assertEquals("ann@example.test", entry.login)
    }

    @Test
    fun `a saved entry lands in the local store and shows as an orphan`() = runTest {
        val secrets = InMemorySecretStore()
        val vault = PasswordVault({ AccessCredentialStore(secrets, it.id) }, { null })
        val entry = PasswordVaultEntry.serviceUser("single", "Nextcloud", "ann", "pw", 5, "dev")
        assertTrue(vault.save(server, entry))
        val stored = AccessCredentialStore(secrets, server.id).load()
        val orphans = AccessAccount.orphans(stored, emptySet())
        assertEquals(listOf("Nextcloud: ann"), orphans.map { it.title })
        assertEquals("pw", orphans.single().password)
        assertEquals("single", orphans.single().host)
    }
}
