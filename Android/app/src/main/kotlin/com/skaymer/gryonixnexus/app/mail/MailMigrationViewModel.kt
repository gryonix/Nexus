package com.skaymer.gryonixnexus.app.mail

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.agentcontrol.AgentInstallContext
import com.skaymer.gryonixnexus.agentcontrol.AgentMailMigration
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationAction
import com.skaymer.gryonixnexus.agentcontrol.MailEngineAdminLogin
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationPassword
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationProgress
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationStage
import com.skaymer.gryonixnexus.agentcontrol.MailMigrationStatus
import com.skaymer.gryonixnexus.app.agent.AgentOutdated
import com.skaymer.gryonixnexus.app.notify.OperationNotices
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.servercontrol.Deployment
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/** What the mail migration screen shows */
data class MailMigrationUiState(
    val status: MailMigrationStatus = MailMigrationStatus.IDLE,
    val isLoaded: Boolean = false,
    val busyText: String? = null,
    val progress: MailMigrationProgress? = null,
    val errorMessage: String? = null,
    val agentOutdated: Boolean = false,
    val passwords: List<MailMigrationPassword>? = null,
    val adminLogin: MailEngineAdminLogin? = null,
    /** The engine to move to, chosen before the migration starts */
    val chosen: ServiceID? = null,
) {
    val isBusy: Boolean get() = busyText != null
}

class MailMigrationViewModel(
    private val scope: CoroutineScope,
    private val migration: suspend (Deployment) -> AgentMailMigration,
    private val context: suspend (Deployment) -> AgentInstallContext,
    private val adopt: (Deployment, ServiceID) -> Unit = { _, _ -> },
    private val rolledBack: (Deployment, ServiceID) -> Unit = { _, _ -> },
    private val release: suspend (Deployment) -> Unit = {},
) {
    private val _state = MutableStateFlow(MailMigrationUiState())
    val state: StateFlow<MailMigrationUiState> = _state.asStateFlow()

    fun load(deployment: Deployment) {
        scope.launch {
            try {
                val status = migration(deployment).status()
                _state.value = _state.value.copy(status = status, isLoaded = true, errorMessage = null, agentOutdated = false)
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                release(deployment)
                _state.value = _state.value.copy(isLoaded = true, errorMessage = reason(failure), agentOutdated = AgentOutdated.matches(failure))
            }
        }
    }

    fun choose(engine: ServiceID) {
        _state.value = _state.value.copy(chosen = engine)
    }

    /** The engine the migration moves to */
    fun targetOf(deployment: Deployment): ServiceID {
        val recorded = _state.value.status.to
        if (recorded.isNotEmpty()) return ServiceID(recorded)
        return _state.value.chosen ?: AgentMailMigration.targetsFrom(sourceOf(deployment)).first()
    }

    fun start(deployment: Deployment, old: ServiceID) {
        val engine = _state.value.chosen ?: AgentMailMigration.targetsFrom(old).first()
        val job = work(deployment, R.string.migration_busy_install) { ops ->
            ops.installTrial(engine, context(deployment)) { chunk -> say(chunk) }
            ops.run(MailMigrationAction.START, old, engine, ::report)
        }
        afterwards(job) {
            if (_state.value.status.stage != MailMigrationStage.IDLE && _state.value.errorMessage == null) {
                showPasswords(deployment)
            }
        }
    }

    fun copy(deployment: Deployment) {
        work(deployment, R.string.migration_busy_copy) { ops ->
            ops.run(MailMigrationAction.COPY, sourceOf(deployment), targetOf(deployment), ::report)
        }
    }

    fun showPasswords(deployment: Deployment) {
        scope.launch {
            try {
                val ops = migration(deployment)
                val rows = ops.passwords()
                _state.value = _state.value.copy(passwords = rows, status = ops.status(), errorMessage = null, agentOutdated = false)
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                release(deployment)
                _state.value = _state.value.copy(errorMessage = reason(failure), agentOutdated = AgentOutdated.matches(failure))
            }
        }
    }

    fun showAdminLogin(deployment: Deployment) {
        scope.launch {
            try {
                val login = migration(deployment).engineAdmin()
                _state.value = _state.value.copy(adminLogin = login, errorMessage = null, agentOutdated = false)
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                release(deployment)
                _state.value = _state.value.copy(errorMessage = reason(failure), agentOutdated = AgentOutdated.matches(failure))
            }
        }
    }

    fun hideAdminLogin() {
        _state.value = _state.value.copy(adminLogin = null)
    }

    fun hidePasswords() {
        _state.value = _state.value.copy(passwords = null)
    }

    fun finalize(deployment: Deployment) {
        val engine = targetOf(deployment)
        val job = work(deployment, R.string.migration_busy_finish) { ops ->
            ops.run(MailMigrationAction.FINALIZE, sourceOf(deployment), engine, ::report)
        }
        afterwards(job) {
            if (_state.value.status.stage == MailMigrationStage.FINALIZED) adopt(deployment, engine)
        }
    }

    fun rollBack(deployment: Deployment) {
        val engine = targetOf(deployment)
        val job = work(deployment, R.string.migration_busy_rollback) { ops ->
            ops.run(MailMigrationAction.ROLLBACK, sourceOf(deployment), engine, ::report)
        }
        afterwards(job) {
            if (_state.value.status.stage != MailMigrationStage.FINALIZED && _state.value.errorMessage == null) {
                rolledBack(deployment, engine)
            }
        }
    }

    /** Drops the migration; the caller then removes the new engine */
    fun cancel(deployment: Deployment, removeNew: (ServiceID) -> Unit) {
        val engine = targetOf(deployment)
        _state.value = _state.value.copy(chosen = engine)
        val job = work(deployment, R.string.migration_busy_cancel) { ops ->
            ops.run(MailMigrationAction.ABANDON, sourceOf(deployment), engine, ::report)
        }
        afterwards(job) {
            if (_state.value.status.stage == MailMigrationStage.IDLE && _state.value.errorMessage == null) removeNew(engine)
        }
    }

    fun refresh(deployment: Deployment) = load(deployment)

    fun reset() {
        _state.value = MailMigrationUiState()
    }

    /** The engine the migration moves away from */
    fun sourceOf(deployment: Deployment): ServiceID {
        val recorded = _state.value.status.from
        if (recorded.isNotEmpty()) return ServiceID(recorded)
        return AgentMailMigration.ENGINES.firstOrNull { it in deployment.services } ?: ServiceID.MAILCOW
    }

    private fun afterwards(job: kotlinx.coroutines.Job?, body: suspend () -> Unit) {
        if (job == null) return
        scope.launch {
            job.join()
            body()
        }
    }

    private fun work(
        deployment: Deployment,
        @StringRes title: Int,
        body: suspend (AgentMailMigration) -> MailMigrationStatus,
    ): kotlinx.coroutines.Job? {
        if (_state.value.isBusy) return null
        val busy = OperationNotices.text(title)
        _state.value = _state.value.copy(busyText = busy, errorMessage = null, agentOutdated = false, progress = null)
        return scope.launch {
            val notice = OperationNotices.start(title, server = deployment.name, text = "")
            try {
                val status = body(migration(deployment))
                _state.value = _state.value.copy(status = status, busyText = null, progress = null)
                notice.finish(OperationNotices.text(R.string.notice_done))
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                release(deployment)
                val fresh = runCatching { migration(deployment).status() }.getOrNull()
                _state.value = _state.value.copy(
                    status = fresh ?: _state.value.status,
                    busyText = null,
                    progress = null,
                    errorMessage = reason(failure), agentOutdated = AgentOutdated.matches(failure),
                )
                notice.finish("", reason(failure))
            }
        }
    }

    private fun report(update: MailMigrationProgress) {
        if (update.mailbox.isEmpty()) say(update.text) else _state.value = _state.value.copy(progress = update)
    }

    private fun say(text: String) {
        val line = text.trim()
        if (line.isNotEmpty()) _state.value = _state.value.copy(busyText = line)
    }

    private fun reason(failure: Exception): String = failure.message ?: failure::class.simpleName.orEmpty()

    companion object {
        fun canMigrate(deployment: Deployment): Boolean =
            deployment.usesAgent && AgentMailMigration.ENGINES.any { it in deployment.services }
    }
}
