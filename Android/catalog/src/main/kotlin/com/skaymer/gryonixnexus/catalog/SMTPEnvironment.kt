package com.skaymer.gryonixnexus.catalog

/** How one service names its outgoing-mail variables */
data class SMTPNames(
    val service: String,
    val fixed: List<Pair<String, String>>,
    val host: String,
    val port: String,
    val security: String,
    val securityValues: List<String>,
    val username: String,
    val password: String,
    val from: String,
)

/** Compose environment lines for a service's outgoing mail */
object SMTPEnvironment {
    /** Lines for the environment block; empty without a host */
    fun lines(context: ServiceContext, names: SMTPNames): String {
        fun setting(name: String) = context.settings.valueForKey("${names.service}_smtp_$name")
        val host = setting("host")
        if (host.isEmpty()) return ""
        val out = StringBuilder()
        names.fixed.forEach { out.append(line(it.first, it.second)) }
        out.append(line(names.host, host))
        out.append(line(names.port, setting("port")))
        out.append(line(names.security, names.securityValues[securityIndex(setting("security"))]))
        if (setting("from").isNotEmpty()) out.append(line(names.from, setting("from")))
        if (setting("username").isNotEmpty()) {
            out.append(line(names.username, setting("username")))
            out.append("\n      ${names.password}: ${SH}{SMTP_PASSWORD:-}")
        }
        return out.toString()
    }

    private fun line(name: String, value: String) = "\n      $name: \"$value\""

    private fun securityIndex(value: String): Int = when (value) {
        "ssl" -> 1
        "none" -> 2
        else -> 0
    }
}
