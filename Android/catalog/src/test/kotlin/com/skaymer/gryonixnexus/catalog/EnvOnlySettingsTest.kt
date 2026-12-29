package com.skaymer.gryonixnexus.catalog

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class EnvOnlySettingsTest {
    private fun compose(id: ServiceID, vararg pairs: Pair<String, String>): String {
        var settings = ServiceSettings()
        for ((key, value) in pairs) settings = settings.withValue(checkNotNull(AppSettingRegistry.setting(key)), value)
        val context = ServiceContext(domain = "example.com", sshUser = "admin", settings = settings)
        return checkNotNull(ServiceRegistry.service(id)?.composeFile(context)).composeContents
    }

    @Test
    fun defaultsKeepTheTimeZoneAndAddNoLines() {
        val text = compose(ServiceID.N8N)
        assertTrue(text.contains("GENERIC_TIMEZONE: UTC"))
        assertFalse(text.contains("EXECUTIONS_DATA"))
        assertFalse(compose(ServiceID.OLLAMA).contains("OLLAMA_KEEP_ALIVE"))
    }

    @Test
    fun changedValuesBecomeEnvironmentLines() {
        val ollama = compose(ServiceID.OLLAMA, "ollama_keep_alive" to "-1", "ollama_flash_attention" to "true")
        assertTrue(ollama.contains("OLLAMA_KEEP_ALIVE: \"-1\"\n      OLLAMA_FLASH_ATTENTION: \"1\""))
        val n8n = compose(ServiceID.N8N, "n8n_timezone" to "Europe/Berlin", "n8n_prune_executions" to "false")
        assertTrue(n8n.contains("GENERIC_TIMEZONE: Europe/Berlin\n      EXECUTIONS_DATA_PRUNE: \"false\""))
        assertTrue(compose(ServiceID.PHOTOPRISM, "photoprism_readonly" to "true").contains("PHOTOPRISM_READONLY: \"true\""))
    }

    @Test
    fun aPublishedAddressReplacesTheHostName() {
        val text = compose(ServiceID.JELLYFIN, "jellyfin_published_url" to "http://10.0.0.5:8096")
        assertTrue(text.contains("JELLYFIN_PublishedServerUrl: \"http://10.0.0.5:8096\""))
    }
}
