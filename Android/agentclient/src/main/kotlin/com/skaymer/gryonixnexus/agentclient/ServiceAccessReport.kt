package com.skaymer.gryonixnexus.agentclient

import gryonixnexusd.v1.ServiceAccess

/** What the agent keeps for one service's access */
data class ServiceAccessReport(
    val service: String,
    val inSync: Boolean,
    /** Ids of what differs: guard, vpn_rule, ports, local_name */
    val problems: List<String>,
    /** The .local name of each site, by public host */
    val localNames: Map<String, String>,
) {
    companion object {
        fun of(wire: ServiceAccess) = ServiceAccessReport(
            service = wire.service,
            inSync = wire.in_sync,
            problems = wire.problems,
            localNames = wire.local_names.associate { it.host to it.alias },
        )
    }
}
