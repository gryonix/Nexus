package com.skaymer.gryonixnexus.app.ui

import kotlin.test.assertEquals
import kotlin.test.assertNull
import org.junit.jupiter.api.Test

class DohClientIdTests {
    @Test
    fun aDeviceNameBecomesAClientId() {
        assertEquals("danila-s-macbook-pro", DohClientId.from("Danila's MacBook Pro"))
        assertEquals("iphone", DohClientId.from("  iPhone  "))
        assertEquals("cafe", DohClientId.from("Café"))
        assertNull(DohClientId.from("—"))
        assertEquals(63, DohClientId.from("a".repeat(80))?.length)
    }

    @Test
    fun theClientIdGoesAfterTheSecret() {
        assertEquals("https://dns.example.com/dns-query/abc/my-mac",
            DohClientId.url("https://dns.example.com/dns-query/abc", "My Mac"))
        assertEquals("https://dns.example.com/dns-query/abc", DohClientId.url("https://dns.example.com/dns-query/abc", ""))
    }
}
