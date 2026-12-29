package com.skaymer.gryonixnexus.catalog

/** The stored value of an app setting, or its default */
fun ServiceSettings.valueOf(setting: AppSetting): String = when (setting.key) {
    "vaultwarden_allow_signups" -> vaultwardenAllowSignups.toString()
    "open_webui_allow_signups" -> openWebUIAllowSignups.toString()
    else -> appSettings[setting.key] ?: setting.defaultValue
}

fun ServiceSettings.isOn(setting: AppSetting): Boolean = valueOf(setting) == "true"

fun ServiceSettings.withValue(setting: AppSetting, value: String): ServiceSettings = when (setting.key) {
    "vaultwarden_allow_signups" -> copy(vaultwardenAllowSignups = value == "true")
    "open_webui_allow_signups" -> copy(openWebUIAllowSignups = value == "true")
    else -> if (setting.isSecret) withSecretMarker(setting.key, value.isNotEmpty())
    else copy(appSettings = appSettings + (setting.key to value))
}

private fun ServiceSettings.withSecretMarker(key: String, isSet: Boolean): ServiceSettings =
    copy(appSettings = if (isSet) appSettings + (key to AppSetting.SECRET_MARKER) else appSettings - key)

fun ServiceSettings.isSecretSet(setting: AppSetting): Boolean =
    appSettings[setting.key] == AppSetting.SECRET_MARKER

fun ServiceSettings.valueForKey(key: String): String =
    AppSettingRegistry.setting(key)?.let { valueOf(it) } ?: ""

fun ServiceSettings.isOnForKey(key: String): Boolean = valueForKey(key) == "true"

/** Stored and different from the default */
fun ServiceSettings.isChanged(key: String): Boolean {
    val setting = AppSettingRegistry.setting(key) ?: return false
    val stored = appSettings[key] ?: return false
    return stored != setting.defaultValue
}

/** Stored at all, even when equal to the default */
fun ServiceSettings.isStored(key: String): Boolean = appSettings.containsKey(key)

/** Entries sent to the agent beyond the typed fields */
val ServiceSettings.appSettingEntries: Map<String, String>
    get() = appSettings.filterKeys { AppSettingRegistry.setting(it)?.isSecret == false }

/** Copies one service's app settings from the edited settings */
fun ServiceSettings.copyingAppSettings(id: ServiceID, edited: ServiceSettings): ServiceSettings =
    AppSettingRegistry.settings(id).fold(this) { merged, setting ->
        merged.withValue(setting, edited.valueOf(setting))
    }
