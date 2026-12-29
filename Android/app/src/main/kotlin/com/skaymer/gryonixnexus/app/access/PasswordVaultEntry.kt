package com.skaymer.gryonixnexus.app.access

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.Deployment
import gryonixnexusd.v1.VaultEntry
import java.util.Locale

/** Builds the vault rows the Save to Passwords buttons write */
object PasswordVaultEntry {
    /** The install-report key of the machine running the service */
    fun hostKey(deployment: Deployment, service: ServiceID): String {
        val node = deployment.nodeRunning(service) ?: deployment.servicesNode ?: deployment.nodes.firstOrNull()
        return node?.let { InstallReportImport.key(it, deployment) } ?: "single"
    }

    fun serviceUserTitle(serviceName: String, login: String): String = "$serviceName: ${login.trim()}"

    fun serviceUser(
        host: String,
        serviceName: String,
        login: String,
        password: String,
        now: Long,
        writer: String,
    ): VaultEntry {
        val cleanLogin = login.trim()
        return row(host, serviceUserTitle(serviceName, cleanLogin), cleanLogin, password, now, writer)
    }

    fun mailbox(host: String, address: String, password: String, now: Long, writer: String): VaultEntry {
        val login = address.trim().lowercase(Locale.ROOT)
        return row(host, "Mailbox: $login", login, password, now, writer)
    }

    private fun row(host: String, title: String, login: String, password: String, now: Long, writer: String) =
        VaultEntry(
            id = AccessCredentialStore.key(host, title), host = host, title = title,
            login = login, password = password, updated_at = now, updated_by = writer,
        )
}
