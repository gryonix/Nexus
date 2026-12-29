package com.skaymer.gryonixnexus.core

import java.security.SecureRandom
import kotlin.math.abs
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min

enum class PasswordCharacterSet { UPPERCASE, LOWERCASE, DIGITS, SYMBOLS }

/** Character sets and length for a generated password */
data class PasswordOptions(
    val length: Int = DEFAULT_LENGTH,
    val sets: Set<PasswordCharacterSet> = PasswordCharacterSet.values().toSet(),
    val avoidLookAlikes: Boolean = false,
) {
    val normalized: PasswordOptions
        get() = copy(
            length = min(max(length, LENGTH_RANGE.first), LENGTH_RANGE.last),
            sets = sets.ifEmpty { setOf(PasswordCharacterSet.LOWERCASE) },
        )

    fun isEnabled(set: PasswordCharacterSet): Boolean = set in normalized.sets

    fun withLength(value: Int): PasswordOptions = copy(length = value).normalized

    /** Keeps the last enabled set on */
    fun withSet(set: PasswordCharacterSet, on: Boolean): PasswordOptions {
        val current = normalized.sets
        if (on) return copy(sets = current + set).normalized
        if (current.size <= 1) return normalized
        return copy(sets = current - set).normalized
    }

    fun characters(set: PasswordCharacterSet): List<Char> {
        val source = when (set) {
            PasswordCharacterSet.UPPERCASE -> UPPERCASE
            PasswordCharacterSet.LOWERCASE -> LOWERCASE
            PasswordCharacterSet.DIGITS -> DIGITS
            PasswordCharacterSet.SYMBOLS -> SYMBOLS
        }
        return source.filter { !avoidLookAlikes || it !in LOOK_ALIKES }.toList()
    }

    companion object {
        val LENGTH_RANGE = 8..64
        const val DEFAULT_LENGTH = 20
        const val UPPERCASE = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        const val LOWERCASE = "abcdefghijklmnopqrstuvwxyz"
        const val DIGITS = "0123456789"
        const val SYMBOLS = "!@#$%^&*()-_=+[]{};:,.?/~"
        const val LOOK_ALIKES = "O0lI1"
    }
}

/** Cryptographically random password generation */
object PasswordGenerator {
    private val secure = SecureRandom()

    fun generate(options: PasswordOptions = PasswordOptions(), random: java.util.Random = secure): String {
        val normalized = options.normalized
        val pools = PasswordCharacterSet.values().filter { normalized.isEnabled(it) }
            .map { normalized.characters(it) }
        val all = pools.flatten()
        val chars = pools.map { it[random.nextInt(it.size)] }.toMutableList()
        while (chars.size < normalized.length) chars.add(all[random.nextInt(all.size)])
        for (i in chars.lastIndex downTo 1) {
            val j = random.nextInt(i + 1)
            val swap = chars[i]; chars[i] = chars[j]; chars[j] = swap
        }
        return chars.joinToString("")
    }
}

enum class PasswordStrength {
    WEAK, FAIR, GOOD, STRONG;

    companion object {
        const val FAIR_BITS = 50.0
        const val GOOD_BITS = 70.0
        const val STRONG_BITS = 90.0
        const val SHORT_LENGTH = 8
        const val SHORT_CAP_BITS = 35.0
        const val PATTERN_CHARACTER_WEIGHT = 0.25
        private const val SYMBOL_POOL_SIZE = 33

        /** Estimated bits of entropy, 0 for an empty password */
        fun entropyBits(password: String): Double {
            val chars = password.codePoints().toArray()
            if (chars.isEmpty()) return 0.0
            val bits = effectiveLength(chars) * (ln(poolSize(chars).toDouble()) / ln(2.0))
            return if (chars.size < SHORT_LENGTH) min(bits, SHORT_CAP_BITS) else bits
        }

        /** Null for an empty password */
        fun rate(password: String): PasswordStrength? {
            if (password.isEmpty()) return null
            val bits = entropyBits(password)
            return when {
                bits >= STRONG_BITS -> STRONG
                bits >= GOOD_BITS -> GOOD
                bits >= FAIR_BITS -> FAIR
                else -> WEAK
            }
        }

        private fun poolSize(chars: IntArray): Int {
            var size = 0
            if (chars.any { it in 97..122 }) size += 26
            if (chars.any { it in 65..90 }) size += 26
            if (chars.any { it in 48..57 }) size += 10
            if (chars.any { it !in 97..122 && it !in 65..90 && it !in 48..57 }) size += SYMBOL_POOL_SIZE
            return size
        }

        private fun effectiveLength(chars: IntArray): Double {
            var total = 1.0
            for (i in 1 until chars.size) {
                total += if (abs(chars[i] - chars[i - 1]) <= 1) PATTERN_CHARACTER_WEIGHT else 1.0
            }
            return total
        }
    }
}
