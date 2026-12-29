package com.skaymer.gryonixnexus.app.ui

import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.app.ui.design.ActionRow
import com.skaymer.gryonixnexus.app.ui.design.Gryonix
import com.skaymer.gryonixnexus.app.ui.design.Metrics
import com.skaymer.gryonixnexus.app.ui.design.ToggleRow
import com.skaymer.gryonixnexus.app.ui.design.ValueRow
import com.skaymer.gryonixnexus.core.PasswordCharacterSet
import com.skaymer.gryonixnexus.core.PasswordGenerator
import com.skaymer.gryonixnexus.core.PasswordOptions
import com.skaymer.gryonixnexus.core.PasswordStrength

private const val PREFERENCES = "password_generator"

private fun loadOptions(context: Context): PasswordOptions {
    val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
    val sets = PasswordCharacterSet.values().filter { prefs.getBoolean(it.name, true) }.toSet()
    return PasswordOptions(
        length = prefs.getInt("length", PasswordOptions.DEFAULT_LENGTH),
        sets = sets,
        avoidLookAlikes = prefs.getBoolean("avoidLookAlikes", false),
    ).normalized
}

private fun saveOptions(context: Context, options: PasswordOptions) {
    val edit = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).edit()
    edit.putInt("length", options.length).putBoolean("avoidLookAlikes", options.avoidLookAlikes)
    PasswordCharacterSet.values().forEach { edit.putBoolean(it.name, options.isEnabled(it)) }
    edit.apply()
}

/** Generate action, options and strength meter for a password field */
@Composable
fun ColumnScope.PasswordGeneratorRows(
    password: String,
    generateLabel: String,
    onGenerated: (String) -> Unit,
) {
    val context = LocalContext.current
    var options by remember { mutableStateOf(loadOptions(context)) }
    var expanded by remember { mutableStateOf(false) }
    val update = { next: PasswordOptions -> options = next; saveOptions(context, next) }
    ActionRow(generateLabel, { onGenerated(PasswordGenerator.generate(options)) })
    ValueRow(
        title = stringResource(R.string.password_options),
        value = null,
        onClick = { expanded = !expanded },
        showDivider = expanded,
    )
    if (expanded) PasswordOptionRows(options, update, lastDivider = password.isNotEmpty())
    PasswordStrengthBar(password)
}

@Composable
private fun PasswordOptionRows(
    options: PasswordOptions,
    onChange: (PasswordOptions) -> Unit,
    lastDivider: Boolean,
) {
    Column(Modifier.padding(horizontal = Metrics.listInset)) {
        Text(stringResource(R.string.password_length, options.length))
        Slider(
            value = options.length.toFloat(),
            onValueChange = { onChange(options.withLength(it.toInt())) },
            valueRange = PasswordOptions.LENGTH_RANGE.first.toFloat()..PasswordOptions.LENGTH_RANGE.last.toFloat(),
        )
    }
    SetToggle(R.string.password_uppercase, PasswordCharacterSet.UPPERCASE, options, onChange)
    SetToggle(R.string.password_lowercase, PasswordCharacterSet.LOWERCASE, options, onChange)
    SetToggle(R.string.password_digits, PasswordCharacterSet.DIGITS, options, onChange)
    SetToggle(R.string.password_symbols, PasswordCharacterSet.SYMBOLS, options, onChange)
    ToggleRow(
        title = stringResource(R.string.password_look_alikes),
        checked = options.avoidLookAlikes,
        onCheckedChange = { onChange(options.copy(avoidLookAlikes = it)) },
        showDivider = lastDivider,
    )
}

@Composable
private fun SetToggle(
    title: Int,
    set: PasswordCharacterSet,
    options: PasswordOptions,
    onChange: (PasswordOptions) -> Unit,
) {
    ToggleRow(
        title = stringResource(title),
        checked = options.isEnabled(set),
        onCheckedChange = { onChange(options.withSet(set, it)) },
    )
}

/** Four-segment meter with a text label */
@Composable
fun PasswordStrengthBar(password: String) {
    val strength = PasswordStrength.rate(password) ?: return
    val color = strength.color()
    val label = stringResource(strength.titleRes())
    val description = stringResource(R.string.password_strength) + ": " + label
    Column(
        Modifier.fillMaxWidth().padding(horizontal = Metrics.listInset, vertical = 8.dp)
            .semantics { contentDescription = description },
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            for (index in 0 until 4) {
                val fill = if (index <= strength.ordinal) color else Gryonix.colors.secondaryLabel.copy(alpha = 0.25f)
                Row(Modifier.weight(1f).height(6.dp).clip(CircleShape).background(fill)) {}
            }
        }
        Text(label, style = MaterialTheme.typography.bodySmall, color = color)
    }
}

@Composable
private fun PasswordStrength.color(): Color = when (this) {
    PasswordStrength.WEAK -> Gryonix.colors.danger
    PasswordStrength.FAIR -> Gryonix.colors.warning
    PasswordStrength.GOOD -> Color(0xFF9DBD1A)
    PasswordStrength.STRONG -> Gryonix.colors.success
}

private fun PasswordStrength.titleRes(): Int = when (this) {
    PasswordStrength.WEAK -> R.string.password_weak
    PasswordStrength.FAIR -> R.string.password_fair
    PasswordStrength.GOOD -> R.string.password_good
    PasswordStrength.STRONG -> R.string.password_strong
}
