package com.skaymer.gryonixnexus.servercontrol

import java.util.concurrent.ConcurrentHashMap

/** Hosts that keep SSH on the classical exchange */
object SshQuantumChoices {
    private val classical: MutableSet<String> = ConcurrentHashMap.newKeySet()

    fun isEnabled(host: String): Boolean = host.lowercase() !in classical

    fun setEnabled(enabled: Boolean, hosts: Collection<String>) {
        for (host in hosts.map { it.lowercase() }) {
            if (enabled) classical.remove(host) else classical.add(host)
        }
    }

    /** Follows the saved list: every server that turned it off */
    fun adopt(deployments: List<Deployment>) {
        val off = deployments.filter { !it.isPostQuantumSshOn }.flatMap { it.sshHostNames }.map { it.lowercase() }.toSet()
        classical.retainAll(off)
        classical.addAll(off)
    }
}

/** Whether SSH to this server uses the quantum-safe exchange */
val Deployment.isPostQuantumSshOn: Boolean get() = postQuantumSsh ?: true

/** Every address the app dials for this server */
val Deployment.sshHostNames: List<String>
    get() = (nodes.map { it.endpoint.host } + entry.host + listOfNotNull(homeWGAddress))
        .filter { it.isNotEmpty() }
        .distinct()
