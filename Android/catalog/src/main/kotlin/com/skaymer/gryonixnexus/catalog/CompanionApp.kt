package com.skaymer.gryonixnexus.catalog

/** A service's own phone app, and where to get it */
data class CompanionApp(
    val name: String,
    val appStoreId: String?,
    val iosUrlScheme: String?,
    val androidPackage: String?,
) {
    val marketUrl: String? get() = androidPackage?.let { "market://details?id=$it" }
    val playStoreUrl: String? get() = androidPackage?.let { "https://play.google.com/store/apps/details?id=$it" }

    companion object {
        val TAILSCALE = CompanionApp("Tailscale", "1470499037", null, "com.tailscale.ipn")
        val GRYONIX_VPN = CompanionApp("gryonixVPN", null, "gryonixvpn", "com.skaymer.gryonixvpn")
    }
}

/** What the "open app" button does for one service */
sealed interface CompanionTarget {
    data class App(val packageName: String) : CompanionTarget
    data class Store(val app: CompanionApp) : CompanionTarget
    data class Web(val url: String) : CompanionTarget
}

object CompanionLauncher {
    /** App if installed, else its store page, else the website */
    fun androidTarget(app: CompanionApp?, installed: (String) -> Boolean, web: String?): CompanionTarget? {
        val pkg = app?.androidPackage
        if (app != null && pkg != null) {
            return if (installed(pkg)) CompanionTarget.App(pkg) else CompanionTarget.Store(app)
        }
        return web?.let { CompanionTarget.Web(it) }
    }
}
