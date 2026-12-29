package com.skaymer.gryonixnexus.app.ui

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.MoreHoriz
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.layout.size
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.BarIconButton

class FleetBarCommands {
    enum class Command { ADD_SERVER, IMPORT, EXPORT_SEVERAL, REORDER, LOOK, EVENTS }

    var pending by mutableStateOf<Command?>(null)
        private set

    var count by mutableIntStateOf(0)

    fun ask(command: Command) { pending = command }

    fun taken() { pending = null }
}

@Composable
fun FleetBarMenu(commands: FleetBarCommands, modifier: Modifier = Modifier) {
    var open by remember { mutableStateOf(false) }
    if (commands.count > 0) EventsBell { commands.ask(FleetBarCommands.Command.EVENTS) }
    BarIconButton(onClick = { open = true }, modifier = modifier) {
        Icon(
            Icons.Filled.MoreHoriz,
            contentDescription = stringResource(R.string.fleet_more),
            
        )
    }
    DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
        DropdownMenuItem(
            text = { Text(stringResource(R.string.add_server)) },
            onClick = {
                open = false
                commands.ask(FleetBarCommands.Command.ADD_SERVER)
            },
        )
        DropdownMenuItem(
            text = { Text(stringResource(R.string.transfer_import)) },
            onClick = {
                open = false
                commands.ask(FleetBarCommands.Command.IMPORT)
            },
        )
        if (commands.count > 0) {
            DropdownMenuItem(
                text = { Text(stringResource(R.string.transfer_export)) },
                onClick = {
                    open = false
                    commands.ask(FleetBarCommands.Command.EXPORT_SEVERAL)
                },
            )
        }
        if (commands.count > 1) {
            HorizontalDivider()
            DropdownMenuItem(
                text = { Text(stringResource(R.string.reorder_servers)) },
                onClick = {
                    open = false
                    commands.ask(FleetBarCommands.Command.REORDER)
                },
            )
        }
        HorizontalDivider()
        DropdownMenuItem(
            text = { Text(stringResource(R.string.card_look_title)) },
            onClick = {
                open = false
                commands.ask(FleetBarCommands.Command.LOOK)
            },
        )
    }
}

class MetricsBarCommands {
    enum class Command { ADD_PANEL, ARRANGE, CHARTS }

    var pending by mutableStateOf<Command?>(null)
        private set

    /** Whether there is anything to add a panel ABOUT */
    var canAdd by mutableStateOf(false)

    var canArrange by mutableStateOf(false)

    fun ask(command: Command) { pending = command }

    fun taken() { pending = null }
}

/** The plus and the "…", in the shell's bar */
@Composable
fun MetricsBarActions(commands: MetricsBarCommands) {
    var open by remember { mutableStateOf(false) }
    BarIconButton(
        onClick = { commands.ask(MetricsBarCommands.Command.ADD_PANEL) },
        enabled = commands.canAdd,
    ) {
        Icon(
            Icons.Filled.Add,
            contentDescription = stringResource(R.string.metrics_add_panel),
            
        )
    }
    BarIconButton(onClick = { open = true }) {
        Icon(
            Icons.Filled.MoreHoriz,
            contentDescription = stringResource(R.string.metrics_board_options),
            
        )
    }
    DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
        DropdownMenuItem(
            text = { Text(stringResource(R.string.metrics_arrange_panels)) },
            enabled = commands.canArrange,
            onClick = {
                open = false
                commands.ask(MetricsBarCommands.Command.ARRANGE)
            },
        )
        DropdownMenuItem(
            text = { Text(stringResource(R.string.settings_appearance_charts)) },
            onClick = {
                open = false
                commands.ask(MetricsBarCommands.Command.CHARTS)
            },
        )
    }
}

class ServerBarCommands {
    enum class Command { CONNECTION, SECTIONS }

    var pending by mutableStateOf<Command?>(null)
        private set

    fun ask(command: Command) { pending = command }

    fun taken() { pending = null }
}

/** The server page menu */
@Composable
fun ServerBarMenu(commands: ServerBarCommands) {
    var open by remember { mutableStateOf(false) }
    BarIconButton(onClick = { open = true }) {
        Icon(Icons.Filled.MoreHoriz, contentDescription = stringResource(R.string.server_menu_more))
    }
    DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
        listOf(
            ServerBarCommands.Command.CONNECTION to R.string.server_menu_connection,
            ServerBarCommands.Command.SECTIONS to R.string.settings_server_screen,
        ).forEach { (command, title) ->
            DropdownMenuItem(
                text = { Text(stringResource(title)) },
                onClick = {
                    open = false
                    commands.ask(command)
                },
            )
        }
    }
}
