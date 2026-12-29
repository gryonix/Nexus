package com.skaymer.gryonixnexus.catalog

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNotNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.DynamicTest
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.TestFactory

class AppSettingsGoldenTest {
    private val variants: List<JsonObject> by lazy {
        val text = checkNotNull(javaClass.getResourceAsStream("/swift-app-settings-golden.json")) {
            "the Swift-dumped app settings golden is missing"
        }.bufferedReader().readText()
        (Json.parseToJsonElement(text) as JsonArray).map { it as JsonObject }
    }

    private fun JsonObject.string(key: String): String = this[key]!!.jsonPrimitive.content

    private val catalogIds: Set<ServiceID> by lazy { ServiceRegistry.all.map { it.id }.toSet() }

    private fun contextFor(variant: JsonObject): ServiceContext {
        val setting = checkNotNull(AppSettingRegistry.setting(variant.string("key")))
        return ServiceContext(
            domain = "example.com",
            additionalDomains = listOf("example.org"),
            sshUser = "admin",
            settings = given(variant).withValue(setting, variant.string("value")),
            language = AppLanguage.EN,
            installedServices = catalogIds
        )
    }

    private fun given(variant: JsonObject): ServiceSettings =
        (variant["given"] as JsonObject).entries.fold(ServiceSettings()) { settings, (key, value) ->
            settings.withValue(checkNotNull(AppSettingRegistry.setting(key)), value.jsonPrimitive.content)
        }

    @TestFactory
    fun everyVariantGeneratesWhatSwiftGenerates(): List<DynamicTest> = variants.map { variant ->
        DynamicTest.dynamicTest("${variant.string("key")}=${variant.string("value")}") {
            val service = checkNotNull(ServiceRegistry.service(ServiceID(variant.string("service"))))
            val context = contextFor(variant)
            assertEquals(variant.string("composeContents"), service.composeFile(context)?.composeContents)
            val steps = (variant["setupSteps"] as JsonArray).map { it.jsonPrimitive.content }
            assertEquals(steps, service.setupSteps(context))
        }
    }

    @Test
    fun theDescriptorsMatchTheSwiftOnes() {
        val dumped = variants.map { it.string("key") }.toSet()
        assertEquals(AppSettingRegistry.all.map { it.key }.toSet(), dumped)
        for (variant in variants) {
            val setting = checkNotNull(AppSettingRegistry.setting(variant.string("key")))
            assertEquals(setting.defaultValue, variant.string("defaultValue"))
            assertEquals(setting.group.rawValue, variant.string("group"))
            assertEquals(setting.needsRestart, variant.string("needsRestart").toBoolean())
            if (setting.allowedValues.isNotEmpty()) assertTrue(variant.string("value") in setting.allowedValues)
        }
    }

    @Test
    fun anUntouchedSettingReadsAsItsDefaultAndTheLegacyFieldStaysTyped() {
        val setting = checkNotNull(AppSettingRegistry.setting("vaultwarden_allow_signups"))
        val open = ServiceSettings().withValue(setting, "true")
        assertTrue(open.vaultwardenAllowSignups)
        assertTrue(open.appSettings.isEmpty())
        assertEquals("false", ServiceSettings().valueOf(setting))
        assertNotNull(AppSettingRegistry.setting("nextcloud_upload_limit"))
        assertEquals("512M", ServiceSettings().valueForKey("nextcloud_upload_limit"))
    }

    @Test
    fun openWebUIRegistrationIsTypedAndRuntimeSettingsNeedNoRestart() {
        val signups = checkNotNull(AppSettingRegistry.setting("open_webui_allow_signups"))
        val open = ServiceSettings().withValue(signups, "true")
        assertTrue(open.openWebUIAllowSignups)
        assertTrue(open.appSettings.isEmpty())
        for (key in listOf("open_webui_allow_signups", "open_webui_default_role", "gitlab_open_registration")) {
            val setting = checkNotNull(AppSettingRegistry.setting(key))
            assertTrue(!setting.needsRestart, key)
            assertEquals(AppSetting.Group.ACCESS, setting.group, key)
        }
        assertTrue(checkNotNull(AppSettingRegistry.setting("crafty_timezone")).needsRestart)
    }

    @Test
    fun liveSettingsNeedNoRestartAndTheRegionIsTwoCapitals() {
        for (setting in AppSettingRegistryRuntime.all) {
            assertTrue(!setting.needsRestart, setting.key)
            assertNotNull(AppSettingRegistry.setting(setting.key), setting.key)
        }
        assertTrue(AppSetting.Validation.REGION.accepts("DE") && AppSetting.Validation.REGION.accepts(""))
        assertTrue(!AppSetting.Validation.REGION.accepts("de") && !AppSetting.Validation.REGION.accepts("DEU"))
    }

    @Test
    fun theSecretStaysOutOfTheProfileAndTheEntries() {
        val setting = checkNotNull(AppSettingRegistry.setting("forgejo_smtp_password"))
        val stored = ServiceSettings().withValue(setting, "hunter2")
        assertEquals(AppSetting.SECRET_MARKER, stored.appSettings[setting.key])
        assertTrue(stored.isSecretSet(setting))
        assertTrue(stored.appSettingEntries.isEmpty())
        assertTrue(!stored.withValue(setting, "").isSecretSet(setting))
    }

    @Test
    fun textValidationRejectsWhatCouldBreakTheFile() {
        assertTrue(AppSetting.Validation.HOST.accepts("smtp.example.com"))
        assertTrue(!AppSetting.Validation.HOST.accepts("a b"))
        assertTrue(!AppSetting.Validation.LINE.accepts("a\"b"))
        assertTrue(!AppSetting.Validation.EMAIL.accepts("a\nb"))
        assertTrue(!AppSetting.Validation.LINE.accepts("a\$b"))
        assertTrue(AppSetting.Validation.EMAIL.accepts("me@example.com"))
        assertTrue(AppSetting.Validation.HOST_LIST.accepts("a.com,b.org"))
        assertTrue(!AppSetting.Validation.HOST_LIST.accepts("a.com b.org"))
        assertTrue(AppSetting.Validation.NAME.accepts("Our Server: Fun!"))
        assertTrue(!AppSetting.Validation.NAME.accepts("a\"b"))
        assertTrue(!AppSetting.Validation.NAME.accepts("x".repeat(60)))
    }
}
