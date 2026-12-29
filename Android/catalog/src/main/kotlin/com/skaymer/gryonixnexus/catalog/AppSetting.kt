package com.skaymer.gryonixnexus.catalog

/** One app setting of a service, described as data */
data class AppSetting(
    val key: String,
    val service: ServiceID,
    val group: Group,
    val kind: Kind,
    val defaultValue: String,
    val title: String,
    val note: String,
    val needsRestart: Boolean = false,
    val confirmation: Confirmation? = null
) {
    enum class Group(val rawValue: String) { ACCESS("access"), PARAMETERS("parameters"), MAIL("mail"), CONFIG_FILE("configFile") }

    data class Choice(val value: String, val title: String)

    sealed interface Kind {
        data object Toggle : Kind
        data class Choices(val choices: List<Choice>) : Kind
        data class Number(val unit: String, val range: IntRange) : Kind
        data class Text(val placeholder: String, val validation: Validation) : Kind
        data object Secret : Kind
    }

    /** Which characters a free text value may hold */
    enum class Validation {
        HOST, LINE, EMAIL, HOST_LIST, NAME, REGION;

        fun accepts(value: String): Boolean = when (this) {
            REGION -> value.isEmpty() || (value.length == 2 && value.all { it in 'A'..'Z' })
            HOST -> value.all { it.code < 128 && (it.isLetterOrDigit() || it in ".-:_") }
            HOST_LIST -> value.all { it.code < 128 && (it.isLetterOrDigit() || it in ".-,_") }
            NAME -> value.length <= 59 && value.all { it.code < 128 && (it.isLetterOrDigit() || it in " .,!?-_:()[]+&/") }
            LINE, EMAIL -> value.none { it.code < 32 || it in "\"'\\$`#" }
        }
    }

    val isSecret: Boolean get() = kind == Kind.Secret

    /** Asks before a value that weakens access is applied */
    data class Confirmation(
        val triggerValue: String,
        val title: String,
        val message: String,
        val button: String
    )

    fun confirmationFor(value: String): Confirmation? =
        confirmation?.takeIf { it.triggerValue == value }

    /** Values the setting accepts; empty for a free number */
    val allowedValues: List<String>
        get() = when (kind) {
            Kind.Toggle -> listOf("true", "false")
            is Kind.Choices -> kind.choices.map { it.value }
            is Kind.Number, is Kind.Text, Kind.Secret -> emptyList()
        }

    companion object {
        /** Sent instead of a secret to remove it */
        const val SECRET_CLEAR = "\u0000clear"

        /** Stored in the profile instead of a secret */
        const val SECRET_MARKER = "set"

        fun choices(values: List<String>): Kind = Kind.Choices(values.map { Choice(it, it) })
    }
}
