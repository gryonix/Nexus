package com.skaymer.gryonixnexus.app.access

import com.skaymer.gryonixnexus.agentcontrol.AgentVaultOperations
import com.skaymer.gryonixnexus.servercontrol.Deployment
import gryonixnexusd.v1.VaultEntry
import kotlinx.coroutines.CancellationException

/** Saves one credential locally, then to the server vault */
class PasswordVault(
    private val credentials: (Deployment) -> AccessCredentialStore,
    private val vault: suspend (Deployment) -> AgentVaultOperations?,
    private val release: suspend (Deployment) -> Unit = {},
) {
    /** True when every store the deployment uses took the entry */
    suspend fun save(deployment: Deployment, entry: VaultEntry): Boolean {
        val local = runCatching { storeLocally(deployment, entry) }.isSuccess
        val remote = pushToServer(deployment, entry)
        return local && remote
    }

    private fun storeLocally(deployment: Deployment, entry: VaultEntry) {
        val store = credentials(deployment)
        val key = AccessCredentialStore.key(entry.host, entry.title)
        store.save(store.load() + (key to AccessCredential(entry.login, entry.password, entry.token)))
    }

    private suspend fun pushToServer(deployment: Deployment, entry: VaultEntry): Boolean {
        val operations = vault(deployment) ?: return true
        return try {
            operations.save(listOf(entry))
            true
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (_: Exception) {
            false
        } finally {
            release(deployment)
        }
    }
}
