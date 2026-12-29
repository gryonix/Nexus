package com.skaymer.gryonixnexus.catalog

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

class ServiceAdminTest {
    private val expected = mapOf(
        "adguard-home" to "/", "anythingllm" to "/settings", "crafty-controller" to "/panel/dashboard",
        "forgejo" to "/-/admin", "gitlab" to "/admin", "home-assistant" to "/config",
        "immich" to "/admin", "jellyfin" to "/web/#/dashboard", "litellm" to "/ui",
        "mailcow" to "/admin", "mailu" to "/admin", "stalwart" to "/admin", "n8n" to "/settings",
        "nextcloud" to "/settings/admin", "open-webui" to "/admin", "passbolt" to "/app/administration",
        "photoprism" to "/library/settings", "pihole" to "/admin", "seafile" to "/sys/",
        "vaultwarden" to "/admin", "vpn-panel" to "/",
    )

    @Test
    fun `every admin path matches the table`() {
        val actual = ServiceRegistry.all.filter { it.adminPath != null }
            .associate { it.id.rawValue to it.adminPath }
        assertEquals(expected, actual)
    }

    @Test
    fun `url joins site and path`() {
        assertEquals("https://a.example.org/admin", ServiceAdmin.url("https://a.example.org", "/admin"))
        assertEquals("https://a.example.org/web/#/dashboard", ServiceAdmin.url("https://a.example.org", "/web/#/dashboard"))
        assertEquals("https://a.example.org/", ServiceAdmin.url("https://a.example.org", "/"))
    }

    @Test
    fun `trailing slash and site path are kept`() {
        assertEquals("https://a.example.org/admin", ServiceAdmin.url("https://a.example.org/", "/admin"))
        assertEquals("https://a.example.org/sub/sys/", ServiceAdmin.url("https://a.example.org/sub/", "/sys/"))
    }

    @Test
    fun `no path or no site means no url`() {
        assertNull(ServiceAdmin.url("https://a.example.org", null))
        assertNull(ServiceAdmin.url(null, "/admin"))
        assertNull(ServiceRegistry.all.first { it.id == ServiceID.HEADSCALE }.adminPath)
        assertNull(ServiceRegistry.all.first { it.id == ServiceID.AUTHELIA }.adminPath)
    }
}
