package com.skaymer.gryonixnexus.core

import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class PasswordGeneratorTests {
    @Test
    fun lengthIsClamped() {
        assertEquals(8, PasswordOptions(length = 3).normalized.length)
        assertEquals(64, PasswordOptions(length = 500).normalized.length)
        assertEquals(20, PasswordOptions().length)
    }

    @Test
    fun generatedLengthMatches() {
        for (length in listOf(8, 20, 64)) {
            assertEquals(length, PasswordGenerator.generate(PasswordOptions(length = length)).length)
        }
    }

    @Test
    fun everyEnabledSetAppears() {
        repeat(300) {
            val password = PasswordGenerator.generate(PasswordOptions(length = 8))
            assertTrue(password.any { it in PasswordOptions.UPPERCASE })
            assertTrue(password.any { it in PasswordOptions.LOWERCASE })
            assertTrue(password.any { it in PasswordOptions.DIGITS })
            assertTrue(password.any { it in PasswordOptions.SYMBOLS })
        }
    }

    @Test
    fun disabledSetNeverAppears() {
        val options = PasswordOptions(length = 40)
            .withSet(PasswordCharacterSet.SYMBOLS, false).withSet(PasswordCharacterSet.DIGITS, false)
        repeat(100) {
            val password = PasswordGenerator.generate(options)
            assertFalse(password.any { it in PasswordOptions.SYMBOLS })
            assertFalse(password.any { it in PasswordOptions.DIGITS })
        }
    }

    @Test
    fun lastSetCannotBeDisabled() {
        val options = PasswordOptions(sets = setOf(PasswordCharacterSet.DIGITS))
        assertEquals(setOf(PasswordCharacterSet.DIGITS), options.withSet(PasswordCharacterSet.DIGITS, false).sets)
        assertEquals(setOf(PasswordCharacterSet.LOWERCASE), PasswordOptions(sets = emptySet()).normalized.sets)
    }

    @Test
    fun lookAlikesAreAvoided() {
        val options = PasswordOptions(length = 64, avoidLookAlikes = true)
        repeat(100) {
            assertFalse(PasswordGenerator.generate(options).any { it in PasswordOptions.LOOK_ALIKES })
        }
    }

    @Test
    fun passwordsDiffer() {
        assertNotEquals(PasswordGenerator.generate(), PasswordGenerator.generate())
    }

    @Test
    fun emptyHasNoRating() {
        assertNull(PasswordStrength.rate(""))
        assertEquals(0.0, PasswordStrength.entropyBits(""))
    }

    @Test
    fun knownPasswords() {
        val cases = listOf(
            "abc" to PasswordStrength.WEAK, "password" to PasswordStrength.WEAK,
            "aaaaaaaaaaaa" to PasswordStrength.WEAK, "12345678" to PasswordStrength.WEAK,
            "abcdefghijkl" to PasswordStrength.WEAK, "Tr0ub4dor" to PasswordStrength.FAIR,
            "Tr0ub4dor&3x" to PasswordStrength.GOOD,
            "correcthorsebat" to PasswordStrength.FAIR, "Summer2024!x" to PasswordStrength.GOOD,
            "kT9#mQ2\$vL7!xR4@wZ8%" to PasswordStrength.STRONG,
        )
        for ((password, expected) in cases) assertEquals(expected, PasswordStrength.rate(password), password)
    }

    @Test
    fun shortPasswordsAreWeak() {
        assertEquals(PasswordStrength.WEAK, PasswordStrength.rate("kT9#mQ2"))
    }

    @Test
    fun fixedEntropyValues() {
        val cases = listOf(
            "password" to 34.08, "Tr0ub4dor" to 53.59, "kT9#mQ2\$vL7!xR4@wZ8%" to 131.4,
            "abc" to 7.05, "aaaaaaaaaaaa" to 17.63,
        )
        for ((password, bits) in cases) {
            assertEquals(bits, PasswordStrength.entropyBits(password), 0.01, password)
        }
    }

    @Test
    fun defaultGeneratedPasswordIsStrong() {
        repeat(50) { assertEquals(PasswordStrength.STRONG, PasswordStrength.rate(PasswordGenerator.generate())) }
    }
}
