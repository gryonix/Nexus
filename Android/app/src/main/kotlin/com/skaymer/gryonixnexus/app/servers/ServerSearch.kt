package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.ServiceRegistry
import com.skaymer.gryonixnexus.servercontrol.Deployment

/** Matches a server by name, address, service or site */
object ServerSearch {
    fun matches(deployment: Deployment, query: String): Boolean {
        val wanted = query.trim()
        if (wanted.isEmpty()) return true
        return terms(deployment).any { it.contains(wanted, ignoreCase = true) }
    }

    /** Every text a search looks at */
    fun terms(deployment: Deployment): List<String> {
        val terms = mutableListOf(deployment.name, deployment.domain, deployment.entry.host)
        terms += deployment.additionalDomains + deployment.tags
        val context = deployment.serviceContext
        deployment.services.forEach { id ->
            val service = ServiceRegistry.service(id) ?: return@forEach
            terms += service.displayName
            service.webIngress(context)?.hostname?.let { terms += it }
        }
        return terms.filter { it.isNotEmpty() }
    }
}
