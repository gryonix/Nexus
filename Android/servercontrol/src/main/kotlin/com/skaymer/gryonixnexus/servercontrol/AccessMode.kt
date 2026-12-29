package com.skaymer.gryonixnexus.servercontrol

import com.skaymer.gryonixnexus.catalog.ServiceID

/** Who may reach a service */
enum class AccessMode {
    HOME_ONLY,
    HOME_AND_VPN,
    INTERNET;

    val isClosedToInternet: Boolean get() = this != INTERNET

    /** The deployment with this service's switches set to the mode */
    fun applied(id: ServiceID, deployment: Deployment): Deployment = with(deployment) {
        copy(
            homeOnlyServices = if (isClosedToInternet) homeOnlyServices + id else homeOnlyServices - id,
            homeOnlyNoVPN = if (this@AccessMode == HOME_ONLY) homeOnlyNoVPN + id else homeOnlyNoVPN - id,
        )
    }

    companion object {
        fun of(homeOnly: Boolean, noVPN: Boolean): AccessMode =
            if (!homeOnly) INTERNET else if (noVPN) HOME_ONLY else HOME_AND_VPN

        fun of(id: ServiceID, deployment: Deployment): AccessMode =
            of(id in deployment.homeOnlyServices, id in deployment.homeOnlyNoVPN)
    }
}
