package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.catalog.AppSettingRegistry
import com.skaymer.gryonixnexus.catalog.valueOf
import com.skaymer.gryonixnexus.catalog.withValue
import com.skaymer.gryonixnexus.servercontrol.Deployment

/** Server-applied app settings laid over a device's copy */
object AppSettingsSync {
    /** The deployment with the server's known, non-secret values */
    fun adopting(values: Map<String, String>, deployment: Deployment): Deployment {
        var settings = deployment.serviceSettings
        for ((key, value) in values) {
            val setting = AppSettingRegistry.setting(key) ?: continue
            if (setting.isSecret || settings.valueOf(setting) == value) continue
            settings = settings.withValue(setting, value)
        }
        return if (settings == deployment.serviceSettings) deployment else deployment.copy(serviceSettings = settings)
    }
}
