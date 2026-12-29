package com.skaymer.gryonixnexus.agentcontrol

import com.skaymer.gryonixnexus.agentclient.AgentClient
import gryonixnexusd.v1.CreateServiceUserRequest
import gryonixnexusd.v1.ServiceUserList
import gryonixnexusd.v1.UserCapabilities

/** The users of one service, through the agent */
class AgentServiceUsers(
    private val client: AgentClient,
    private val gate: AgentChannelGate? = null,
) {
    suspend fun capabilities(serviceID: String): UserCapabilities =
        agentFailure("users") { gate.gated { client.userCapabilities(serviceID) } }

    suspend fun list(serviceID: String): ServiceUserList =
        agentFailure("users") { gate.gated { client.listServiceUsers(serviceID) } }

    suspend fun create(request: CreateServiceUserRequest): ServiceUserList =
        agentFailure("users") { gate.gated { client.createServiceUser(request) } }

    suspend fun delete(serviceID: String, userID: String): ServiceUserList =
        agentFailure("users") { gate.gated { client.deleteServiceUser(serviceID, userID) } }

    suspend fun setPassword(serviceID: String, userID: String, password: String): ServiceUserList =
        agentFailure("users") { gate.gated { client.setServiceUserPassword(serviceID, userID, password) } }

    suspend fun setRole(serviceID: String, userID: String, role: String): ServiceUserList =
        agentFailure("users") { gate.gated { client.setServiceUserRole(serviceID, userID, role) } }

    suspend fun setEnabled(serviceID: String, userID: String, enabled: Boolean): ServiceUserList =
        agentFailure("users") { gate.gated { client.setServiceUserEnabled(serviceID, userID, enabled) } }

    suspend fun setQuota(serviceID: String, userID: String, quotaBytes: Long): ServiceUserList =
        agentFailure("users") { gate.gated { client.setServiceUserQuota(serviceID, userID, quotaBytes) } }

    suspend fun setAdminToken(serviceID: String, token: String): ServiceUserList =
        agentFailure("users") { gate.gated { client.setServiceAdminToken(serviceID, token) } }
}
