package com.skaymer.gryonixnexus.app.servers.demo

import gryonixnexusd.v1.CreateServiceUserRequest
import gryonixnexusd.v1.ServiceUser
import gryonixnexusd.v1.ServiceUserList
import gryonixnexusd.v1.ServiceUserTarget
import gryonixnexusd.v1.ServiceUsersRequest
import gryonixnexusd.v1.SetServiceUserEnabledRequest
import gryonixnexusd.v1.SetServiceUserPasswordRequest
import gryonixnexusd.v1.SetServiceUserQuotaRequest
import gryonixnexusd.v1.SetServiceUserRoleRequest
import gryonixnexusd.v1.UserCapabilities
import java.util.concurrent.ConcurrentHashMap

/** Made-up users of the demo servers' services */
object DemoServiceUsers {
    private const val PREFIX = "/gryonixnexusd.v1.ServiceUsers/"
    private const val GIGABYTE = 1L shl 30
    private const val MEGABYTE = 1L shl 20
    private val stored = ConcurrentHashMap<String, List<ServiceUser>>()

    private class Refused(val code: String) : Exception()

    fun handles(path: String) = path.startsWith(PREFIX)

    fun answer(path: String, request: ByteArray, machine: DemoAgentMachine): ByteArray {
        val method = path.removePrefix(PREFIX)
        if (method == "GetUserCapabilities") {
            return capabilities(ServiceUsersRequest.ADAPTER.decode(request).service_id).demoPayload()
        }
        val service = ServiceUsersRequest.ADAPTER.decode(request).service_id
        val id = "${machine.deployment.id}|$service"
        var users = stored[id] ?: seed(service)
        var refusal = ""
        try {
            users = mutate(method, request, users)
        } catch (refused: Refused) {
            refusal = refused.code
        }
        stored[id] = users
        return ServiceUserList(users = users, refusal = refusal).demoPayload()
    }

    fun capabilities(serviceId: String) = when (serviceId) {
        "nextcloud" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, can_set_quota = true, roles = listOf("admin", "user"),
        )
        "immich" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_quota = true, roles = listOf("admin", "user"), needs_email = true, user_id_is_email = true,
        )
        "forgejo" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"), needs_email = true,
        )
        "gitlab" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"), needs_email = true,
        )
        "open-webui" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            roles = listOf("admin", "user", "pending"), needs_email = true, user_id_is_email = true,
        )
        "photoprism" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "guest"),
        )
        "mosquitto" -> UserCapabilities(supported = true, can_create = true, can_delete = true, can_set_password = true)
        "authelia" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"), needs_email = true,
        )
        "psono" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_enabled = true,
            roles = listOf("admin", "user"), needs_email = true, user_id_is_email = true,
        )
        "passbolt" -> UserCapabilities(
            supported = true, can_create = true, roles = listOf("admin", "user"),
            needs_email = true, user_id_is_email = true,
        )
        "litellm" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, roles = listOf("admin", "user", "viewer"),
        )
        "anythingllm" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "manager", "default"),
        )
        "crafty-controller" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"),
        )
        "minecraft-java" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, roles = listOf("operator", "player"),
        )
        "minecraft-bedrock" -> UserCapabilities(supported = true, can_create = true, can_delete = true)
        "adguard-home" -> UserCapabilities(supported = true, can_create = true, can_delete = true, can_set_password = true)
        "pihole" -> UserCapabilities(supported = true, can_set_password = true)
        "n8n" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true,
            needs_email = true, user_id_is_email = true,
        )
        "headscale" -> UserCapabilities(supported = true, can_create = true, can_delete = true)
        "home-assistant" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"), note = "admin_token",
        )
        "seafile" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, can_set_quota = true, roles = listOf("admin", "user"),
            needs_email = true, user_id_is_email = true,
        )
        "jellyfin" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_password = true,
            can_set_enabled = true, roles = listOf("admin", "user"),
        )
        "vaultwarden" -> UserCapabilities(
            supported = true, can_create = true, can_delete = true, can_set_enabled = true,
            needs_email = true, user_id_is_email = true,
        )
        else -> UserCapabilities()
    }

    private fun person(
        login: String, name: String, email: String, role: String = "user", enabled: Boolean = true,
        quotaGB: Long = 0, usedMB: Long = 0, self: Boolean = false,
    ) = ServiceUser(
        id = login, login = login, display_name = name, email = email, role = role, enabled = enabled,
        quota_bytes = quotaGB * GIGABYTE, used_bytes = usedMB * MEGABYTE, is_self = self,
    )

    private fun seed(service: String) = when (service) {
        "vaultwarden" -> vaultwardenSeed()
        "immich" -> immichSeed()
        "jellyfin" -> jellyfinSeed()
        "seafile" -> seafileSeed()
        "forgejo" -> forgejoSeed()
        "gitlab" -> gitlabSeed()
        "open-webui" -> openWebUiSeed()
        "photoprism" -> photoprismSeed()
        "home-assistant" -> homeAssistantSeed()
        "headscale" -> headscaleSeed()
        "n8n" -> n8nSeed()
        "pihole" -> piholeSeed()
        "adguard-home" -> adguardSeed()
        "minecraft-bedrock" -> minecraftBedrockSeed()
        "minecraft-java" -> minecraftJavaSeed()
        "crafty-controller" -> craftySeed()
        "anythingllm" -> anythingllmSeed()
        "litellm" -> litellmSeed()
        "passbolt" -> passboltSeed()
        "psono" -> psonoSeed()
        "authelia" -> autheliaSeed()
        "mosquitto" -> mosquittoSeed()
        else -> nextcloudSeed()
    }

    private fun vaultwardenSeed() = listOf(
        person("anna@example.org", "Anna", "anna@example.org"),
        person("boris@example.org", "Boris", "boris@example.org", enabled = false),
        person("clara@example.org", "", "clara@example.org"),
        person("family@example.com", "Family", "family@example.com"),
    )

    private fun forgejoSeed() = listOf(
        person("anna", "Anna", "anna@example.org"),
        person("boris", "Boris", "boris@example.org", enabled = false),
        person("clara", "", "clara@example.org"),
        person("operator", "", "operator@example.org", role = "admin", self = true),
    )

    private fun gitlabSeed() = listOf(
        person("anna", "Anna", "anna@example.org"),
        person("boris", "Boris", "boris@example.org", enabled = false),
        person("clara", "Clara", "clara@example.org"),
        person("root", "Administrator", "operator@example.org", role = "admin", self = true),
    )

    private fun openWebUiSeed() = listOf(
        person("anna@example.org", "Anna", "anna@example.org"),
        person("boris@example.org", "Boris", "boris@example.org", role = "pending"),
        person("clara@example.org", "Clara", "clara@example.org"),
        person("operator@example.org", "Operator", "operator@example.org", role = "admin", self = true),
    )

    private fun photoprismSeed() = listOf(
        person("anna", "Anna", "anna@example.org", role = "guest"),
        person("boris", "Boris", "", role = "guest", enabled = false),
        person("family", "Family", "family@example.com", role = "guest"),
        person("operator", "Operator", "operator@example.org", role = "admin", self = true),
    )

    private fun mosquittoSeed() = listOf(
        person("anna", "", ""),
        person("garden-sensors", "", ""),
        person("homeassistant", "", "", self = true),
        person("zigbee2mqtt", "", "", self = true),
    )

    private fun autheliaSeed() = listOf(
        person("anna", "Anna", "anna@example.org"),
        person("boris", "Boris", "boris@example.org", enabled = false),
        person("clara", "Clara", "clara@example.org"),
        person("operator", "operator", "operator@example.org", role = "admin", self = true),
    )

    private fun psonoSeed() = listOf(
        person("anna@example.org", "", "anna@example.org"),
        person("boris@example.org", "", "boris@example.org", enabled = false),
        person("family@example.com", "", "family@example.com"),
        person("operator@example.org", "", "operator@example.org", role = "admin", self = true),
    )

    private fun passboltSeed() = listOf(
        person("anna@example.org", "Anna Example", "anna@example.org"),
        person("boris@example.org", "Boris Example", "boris@example.org"),
        person("family@example.com", "Family", "family@example.com"),
        person("operator@example.org", "Operator Admin", "operator@example.org", role = "admin", self = true),
    )

    private fun litellmSeed() = listOf(
        person("anna", "", "anna@example.org"),
        person("boris", "", "", role = "viewer"),
        person("family", "", "family@example.com"),
        person("operator", "", "operator@example.org", role = "admin"),
    )

    private fun anythingllmSeed() = listOf(
        person("anna", "", "", role = "default"),
        person("boris", "", "", role = "manager", enabled = false),
        person("clara", "", "", role = "default"),
        person("operator", "", "", role = "admin", self = true),
    )

    private fun craftySeed() = listOf(
        person("admin", "", "admin@example.org", role = "admin", self = true),
        person("anna", "", "anna@example.org"),
        person("boris", "", "", enabled = false),
        person("kids", "", ""),
    )

    private fun minecraftJavaSeed() = listOf(
        person("Anna_Builds", "", "", role = "player"),
        person("BorisMines", "", "", role = "player"),
        person("Kid_Creeper", "", "", role = "player"),
        person("Operator", "", "", role = "operator"),
    )

    private fun minecraftBedrockSeed() = listOf(
        person("AnnaPlays", "", "", role = ""),
        person("BorisPlays", "", "", role = ""),
        person("KidCreeper", "", "", role = ""),
    )

    private fun adguardSeed() = listOf(
        person("anna", "", "", role = ""),
        person("operator", "", "", role = ""),
        person("tv-room", "", "", role = ""),
    )

    private fun piholeSeed() = listOf(
        person("admin", "", "", role = "", self = true),
    )

    private fun n8nSeed() = listOf(
        person("anna@example.org", "Anna Example", "anna@example.org"),
        person("boris@example.org", "", "boris@example.org"),
        person("family@example.com", "Family", "family@example.com"),
        person("operator@example.org", "Operator Admin", "operator@example.org", role = "admin", self = true),
    )

    private fun headscaleSeed() = listOf(
        person("anna", "", "", role = ""),
        person("boris", "", "", role = ""),
        person("family.phones", "", "", role = ""),
    )

    private fun homeAssistantSeed() = listOf(
        person("anna", "Anna", ""),
        person("boris", "Boris", "", enabled = false),
        person("tablet", "Kitchen tablet", ""),
        person("operator", "Operator", "", role = "admin", self = true),
    )

    private fun seafileSeed() = listOf(
        person("anna@example.org", "Anna", "anna@example.org", quotaGB = 5, usedMB = 1900),
        person("boris@example.org", "Boris", "boris@example.org", enabled = false, quotaGB = 2, usedMB = 2000),
        person("family@example.com", "Family", "family@example.com", quotaGB = 50, usedMB = 8200),
        person("operator@example.org", "Operator", "operator@example.org", role = "admin", usedMB = 64, self = true),
    )

    private fun jellyfinSeed() = listOf(
        person("anna", "anna", ""),
        person("boris", "boris", "", enabled = false),
        person("kids", "kids", ""),
        person("operator", "operator", "", role = "admin", self = true),
    )

    private fun immichSeed() = listOf(
        person("anna@example.org", "Anna", "anna@example.org", quotaGB = 10, usedMB = 3200),
        person("boris@example.org", "Boris", "boris@example.org", usedMB = 540),
        person("clara@example.org", "Clara", "clara@example.org", quotaGB = 5, usedMB = 4800),
        person("operator@example.org", "Operator", "operator@example.org", role = "admin", usedMB = 120, self = true),
    )

    private fun nextcloudSeed() = listOf(
        person("anna", "Anna", "anna@example.org", quotaGB = 5, usedMB = 1200),
        person("boris", "Boris", "boris@example.org", enabled = false, quotaGB = 10, usedMB = 9400),
        person("clara", "Clara", "clara@example.org", quotaGB = 2, usedMB = 300),
        person("family", "Family photos", "family@example.com", quotaGB = 50, usedMB = 21000),
        person("guest", "Guest", "", usedMB = 12),
        person("operator", "Operator", "operator@example.org", role = "admin", usedMB = 48, self = true),
    )

    private fun mutate(method: String, request: ByteArray, users: List<ServiceUser>): List<ServiceUser> = when (method) {
        "CreateServiceUser" -> {
            val asked = CreateServiceUserRequest.ADAPTER.decode(request)
            if (asked.password.length < 8 && capabilities(asked.service_id).can_set_password) throw Refused("invalid_password")
            (users + person(asked.login, asked.display_name, asked.email, asked.role, quotaGB = asked.quota_bytes / GIGABYTE))
                .sortedBy { it.login }
        }
        "DeleteServiceUser" -> {
            val asked = ServiceUserTarget.ADAPTER.decode(request)
            edit(users, asked.user_id, protect = true) { it }.filter { it.id != asked.user_id }
        }
        "SetServiceUserRole" -> {
            val asked = SetServiceUserRoleRequest.ADAPTER.decode(request)
            edit(users, asked.user_id, protect = asked.role != "admin") { it.copy(role = asked.role) }
        }
        "SetServiceUserEnabled" -> {
            val asked = SetServiceUserEnabledRequest.ADAPTER.decode(request)
            edit(users, asked.user_id, protect = !asked.enabled) { it.copy(enabled = asked.enabled) }
        }
        "SetServiceUserQuota" -> {
            val asked = SetServiceUserQuotaRequest.ADAPTER.decode(request)
            edit(users, asked.user_id, protect = false) { it.copy(quota_bytes = asked.quota_bytes) }
        }
        "SetServiceUserPassword" -> {
            if (SetServiceUserPasswordRequest.ADAPTER.decode(request).password.length < 8) throw Refused("invalid_password")
            users
        }
        else -> users
    }

    private fun edit(users: List<ServiceUser>, id: String, protect: Boolean, change: (ServiceUser) -> ServiceUser): List<ServiceUser> {
        val found = users.firstOrNull { it.id == id } ?: throw Refused("unknown_user")
        if (protect && found.is_self) throw Refused("cannot_remove_admin")
        return users.map { if (it.id == id) change(it) else it }
    }
}
