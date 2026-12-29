package com.skaymer.gryonixnexus.servercontrol

import com.skaymer.gryonixnexus.catalog.ServiceID
import kotlin.test.assertEquals
import kotlin.test.assertNull
import org.junit.jupiter.api.Test

class MailboxEngineTest {
    @Test
    fun `docker-mailserver is managed with or without an agent`() {
        val services = setOf(ServiceID.DOCKER_MAILSERVER, ServiceID.NEXTCLOUD)
        assertEquals(ServiceID.DOCKER_MAILSERVER, MailboxRouting.engine(services, usesAgent = false))
        assertEquals(ServiceID.DOCKER_MAILSERVER, MailboxRouting.engine(services, usesAgent = true))
    }

    @Test
    fun `mailcow and Mailu mailboxes need the agent`() {
        assertEquals(ServiceID.MAILCOW, MailboxRouting.engine(setOf(ServiceID.MAILCOW), usesAgent = true))
        assertEquals(ServiceID.MAILU, MailboxRouting.engine(setOf(ServiceID.MAILU), usesAgent = true))
        assertEquals(ServiceID.STALWART, MailboxRouting.engine(setOf(ServiceID.MAILCOW, ServiceID.STALWART), usesAgent = true))
        assertNull(MailboxRouting.engine(setOf(ServiceID.MAILCOW), usesAgent = false))
        assertNull(MailboxRouting.engine(setOf(ServiceID.MAILU), usesAgent = false))
    }

    @Test
    fun `Stalwart mailboxes need the agent`() {
        assertEquals(ServiceID.STALWART, MailboxRouting.engine(setOf(ServiceID.STALWART), usesAgent = true))
        assertNull(MailboxRouting.engine(setOf(ServiceID.STALWART), usesAgent = false))
    }

    @Test
    fun `no mail engine means no mailbox screen`() {
        assertNull(MailboxRouting.engine(setOf(ServiceID.NEXTCLOUD), usesAgent = true))
    }
}
