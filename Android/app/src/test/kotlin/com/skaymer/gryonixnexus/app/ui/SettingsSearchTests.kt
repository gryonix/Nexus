package com.skaymer.gryonixnexus.app.ui

import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test

class SettingsSearchTests {
    @Test
    fun matchesIgnoreCaseAndAccents() {
        assertTrue(SettingsSearch.matches("vibr", listOf("Вибрация", "Vibration")))
        assertTrue(SettingsSearch.matches("tone", listOf("Töne und haptisches Feedback")))
        assertTrue(SettingsSearch.matches("ЗВУК", listOf("Звуки и вибрация")))
    }

    @Test
    fun anEmptyQueryFindsNothing() {
        assertFalse(SettingsSearch.matches("  ", listOf("Appearance")))
    }
}
