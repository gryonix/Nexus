package com.skaymer.gryonixnexus.app.ui

import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Key
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch

internal enum class PasswordSaveState { IDLE, SAVING, SAVED, FAILED }

/** Saves a password to Login & Passwords */
@Composable
internal fun SaveToPasswordsRow(
    password: String,
    resetKey: Any,
    showDivider: Boolean = false,
    save: suspend () -> Boolean,
) {
    var state by remember(password, resetKey) { mutableStateOf(PasswordSaveState.IDLE) }
    val scope = rememberCoroutineScope()
    val idle = state == PasswordSaveState.IDLE || state == PasswordSaveState.FAILED
    ActionRow(
        text = stringResource(saveLabel(state)),
        onClick = {
            state = PasswordSaveState.SAVING
            scope.launch {
                state = try {
                    if (save()) PasswordSaveState.SAVED else PasswordSaveState.FAILED
                } catch (cancelled: CancellationException) {
                    throw cancelled
                } catch (_: Exception) {
                    PasswordSaveState.FAILED
                }
            }
        },
        enabled = password.isNotEmpty() && idle,
        showDivider = showDivider,
        leading = { SaveIcon(state) },
    )
}

private fun saveLabel(state: PasswordSaveState): Int = when (state) {
    PasswordSaveState.SAVED -> R.string.password_save_saved
    PasswordSaveState.FAILED -> R.string.password_save_failed
    else -> R.string.password_save
}

@Composable
private fun SaveIcon(state: PasswordSaveState) {
    val tint = Gryonix.colors.accent
    when (state) {
        PasswordSaveState.SAVING -> CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.dp)
        PasswordSaveState.SAVED -> Icon(Icons.Filled.Check, null, Modifier.size(18.dp), tint)
        else -> Icon(Icons.Filled.Key, null, Modifier.size(18.dp), tint)
    }
}
