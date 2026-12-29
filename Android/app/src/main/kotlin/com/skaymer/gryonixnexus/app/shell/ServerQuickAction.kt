package com.skaymer.gryonixnexus.app.shell

import com.skaymer.gryonixnexus.servercontrol.SSHHostID

/** What a long press on a server card can start */
sealed interface ServerQuickAction {
    data object Terminal : ServerQuickAction
    data object Updates : ServerQuickAction
    data class Reboot(val host: SSHHostID) : ServerQuickAction
}
