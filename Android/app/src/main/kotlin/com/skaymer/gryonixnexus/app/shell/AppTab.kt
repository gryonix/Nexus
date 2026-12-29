package com.skaymer.gryonixnexus.app.shell

enum class AppTab(val key: String) {
    SERVERS("servers"),

    METRICS("metrics"),

    CONTAINERS("containers"),

    VPN("vpn"),

    TERMINAL("terminal"),

    AI("ai"),

    CONFIGURATOR("configurator"),
    EVENTS("events"),
    SETTINGS("settings");

    val canBeHidden: Boolean get() = this != SETTINGS

    companion object {
        /** Sections that start off the bar until switched on */
        val HIDDEN_UNTIL_CHOSEN: List<AppTab> = listOf(EVENTS)

        fun of(key: String): AppTab? = entries.firstOrNull { it.key == key }
    }
}
