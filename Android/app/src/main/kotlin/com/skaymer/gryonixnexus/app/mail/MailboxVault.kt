package com.skaymer.gryonixnexus.app.mail

import com.skaymer.gryonixnexus.app.access.PasswordVaultEntry
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.Deployment
import gryonixnexusd.v1.VaultEntry

object MailboxVault {
    fun entry(deployment: Deployment, address: String, password: String, now: Long, writer: String): VaultEntry {
        val engine = MailboxesViewModel.engine(deployment) ?: ServiceID.DOCKER_MAILSERVER
        val host = PasswordVaultEntry.hostKey(deployment, engine)
        return PasswordVaultEntry.mailbox(host, address, password, now, writer)
    }
}
