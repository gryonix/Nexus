package com.skaymer.gryonixnexus.catalog

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class CompanionAppTest {
    private val expected = mapOf(
        "nextcloud" to CompanionApp("Nextcloud", "1125420102", "nc", "com.nextcloud.client"),
        "vaultwarden" to CompanionApp("Bitwarden", "1137397744", "bitwarden", "com.x8bit.bitwarden"),
        "immich" to CompanionApp("Immich", "1613945652", null, "app.alextran.immich"),
        "jellyfin" to CompanionApp("Jellyfin", "1480192618", null, "org.jellyfin.mobile"),
        "home-assistant" to CompanionApp(
            "Home Assistant", "1099568401", "homeassistant", "io.homeassistant.companion.android"),
        "seafile" to CompanionApp("Seafile", "639202512", null, "com.seafile.seadroid2"),
        "passbolt" to CompanionApp("Passbolt", "1569629432", null, "com.passbolt.mobile.android"),
        "psono" to CompanionApp("Psono", "1545581224", null, "com.psono.psono"),
        "minecraft-bedrock" to CompanionApp("Minecraft", "479516143", null, "com.mojang.minecraftpe"),
        "odio" to CompanionApp("Spotify", "324684580", "spotify", "com.spotify.music"),
        "tailscale-node" to CompanionApp.TAILSCALE,
        "headscale" to CompanionApp.TAILSCALE,
        "wireguard-vpn" to CompanionApp("WireGuard", "1441195209", null, "com.wireguard.android"),
        "amnezia-wg" to CompanionApp("AmneziaVPN", "1600529900", null, "org.amnezia.vpn"),
        "openvpn" to CompanionApp("OpenVPN Connect", "590379981", null, "net.openvpn.openvpn"),
        "xray-reality" to CompanionApp.GRYONIX_VPN,
        "shadowsocks" to CompanionApp.GRYONIX_VPN,
        "anythingllm" to CompanionApp("AnythingLLM", null, null, "com.anythingllm"),
    )

    @Test
    fun `every service with an app has exactly the expected values`() {
        val actual = ServiceRegistry.all
            .filter { it.companionApps.isNotEmpty() }
            .associate { it.id.rawValue to it.companionApps.first() }
        assertEquals(expected, actual)
    }

    @Test
    fun `store ids are digits and packages look like packages`() {
        val packagePart = Regex("[A-Za-z][A-Za-z0-9_]*")
        for (service in ServiceRegistry.all) for (app in service.companionApps) {
            app.appStoreId?.let { assertTrue(it.isNotEmpty() && it.all(Char::isDigit), service.id.rawValue) }
            app.androidPackage?.let { pkg ->
                val parts = pkg.split(".")
                assertTrue(parts.size >= 2 && parts.all { packagePart.matches(it) }, pkg)
            }
            app.iosUrlScheme?.let { assertTrue(!it.contains(":"), it) }
        }
    }

    @Test
    fun `the installed app wins over the store and the store over the website`() {
        val app = CompanionApp("X", "42", null, "org.example.x")
        assertEquals(
            CompanionTarget.App("org.example.x"),
            CompanionLauncher.androidTarget(app, { true }, "https://example.org"),
        )
        assertEquals(
            CompanionTarget.Store(app),
            CompanionLauncher.androidTarget(app, { false }, "https://example.org"),
        )
        val iosOnly = CompanionApp("X", "42", null, null)
        assertEquals(
            CompanionTarget.Web("https://example.org"),
            CompanionLauncher.androidTarget(iosOnly, { true }, "https://example.org"),
        )
    }

    @Test
    fun `no app and no website means no button`() {
        assertNull(CompanionLauncher.androidTarget(null, { true }, null))
    }

    @Test
    fun `store links point at market and the play website`() {
        val app = CompanionApp("X", null, null, "org.example.x")
        assertEquals("market://details?id=org.example.x", app.marketUrl)
        assertEquals("https://play.google.com/store/apps/details?id=org.example.x", app.playStoreUrl)
    }

    @Test
    fun `openclaw opens its website only`() {
        val service = ServiceRegistry.all.first { it.id.rawValue == "openclaw" }
        assertTrue(service.companionApps.isEmpty())
        val host = service.webIngress(ServiceContext(domain = "example.com", sshUser = "admin"))!!.hostname
        assertEquals(
            CompanionTarget.Web("https://$host"),
            CompanionLauncher.androidTarget(null, { true }, "https://$host"),
        )
    }
}
