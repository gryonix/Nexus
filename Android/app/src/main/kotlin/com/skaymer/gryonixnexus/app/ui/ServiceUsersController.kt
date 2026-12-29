package com.skaymer.gryonixnexus.app.ui

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.skaymer.gryonixnexus.agentcontrol.AgentServiceUsers
import gryonixnexusd.v1.CreateServiceUserRequest
import gryonixnexusd.v1.ServiceUser
import gryonixnexusd.v1.ServiceUserList
import gryonixnexusd.v1.UserCapabilities
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

/** The edits one user screen sends together */
internal data class UserEdit(
    val password: String = "",
    val role: String,
    val enabled: Boolean,
    val quotaBytes: Long,
) {
    companion object {
        fun of(user: ServiceUser) = UserEdit(role = user.role, enabled = user.enabled, quotaBytes = user.quota_bytes)
    }
}

/** What the users screens show about one service */
internal class ServiceUsersController(
    private val api: suspend () -> AgentServiceUsers,
    private val serviceId: String,
    private val scope: CoroutineScope,
    private val savePassword: (suspend (login: String, password: String) -> Boolean)? = null,
) {
    val canSaveToPasswords: Boolean get() = savePassword != null

    suspend fun saveToPasswords(login: String, password: String): Boolean =
        savePassword?.invoke(login, password) ?: false

    var caps by mutableStateOf(UserCapabilities())
        private set
    var users by mutableStateOf<List<ServiceUser>>(emptyList())
        private set
    var loaded by mutableStateOf(false)
        private set
    var failure by mutableStateOf<String?>(null)
        private set
    var refusal by mutableStateOf<String?>(null)
        private set
    var working by mutableStateOf(false)
        private set

    val asksForToken: Boolean
        get() = caps.note == "admin_token" && (refusal == "needs_admin_token" || refusal == "admin_login_failed")

    fun saveToken(token: String, done: (Boolean) -> Unit) =
        launchStep(done) { it.setAdminToken(serviceId, token) }

    fun userOrNull(id: String): ServiceUser? = users.firstOrNull { it.id == id }

    suspend fun probe() {
        caps = try {
            api().capabilities(serviceId)
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (_: Exception) {
            UserCapabilities()
        }
    }

    suspend fun load() {
        try {
            val service = api()
            caps = service.capabilities(serviceId)
            accept(service.list(serviceId))
            failure = null
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (error: Exception) {
            failure = error.message ?: error::class.simpleName.orEmpty()
        }
        loaded = true
    }

    fun create(request: CreateServiceUserRequest, done: (Boolean) -> Unit) =
        launchStep(done) { it.create(request.copy(service_id = serviceId)) }

    fun delete(user: ServiceUser, done: (Boolean) -> Unit) =
        launchStep(done) { it.delete(serviceId, user.id) }

    fun apply(edit: UserEdit, user: ServiceUser, done: () -> Unit) {
        scope.launch {
            working = true
            val steps = buildList<suspend (AgentServiceUsers) -> ServiceUserList> {
                if (edit.password.isNotEmpty()) add { it.setPassword(serviceId, user.id, edit.password) }
                if (edit.role != user.role) add { it.setRole(serviceId, user.id, edit.role) }
                if (edit.enabled != user.enabled) add { it.setEnabled(serviceId, user.id, edit.enabled) }
                if (edit.quotaBytes != user.quota_bytes) add { it.setQuota(serviceId, user.id, edit.quotaBytes) }
            }
            for (step in steps) if (!run(step)) break
            working = false
            done()
        }
    }

    private fun launchStep(done: (Boolean) -> Unit, call: suspend (AgentServiceUsers) -> ServiceUserList) {
        scope.launch {
            working = true
            val ok = run(call)
            working = false
            done(ok)
        }
    }

    private suspend fun run(call: suspend (AgentServiceUsers) -> ServiceUserList): Boolean =
        try {
            val list = call(api())
            accept(list)
            failure = null
            list.refusal.isEmpty()
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (error: Exception) {
            failure = error.message ?: error::class.simpleName.orEmpty()
            false
        }

    private fun accept(list: ServiceUserList) {
        if (list.refusal.isEmpty() || list.users.isNotEmpty()) users = list.users
        refusal = list.refusal.ifEmpty { null }
    }
}
