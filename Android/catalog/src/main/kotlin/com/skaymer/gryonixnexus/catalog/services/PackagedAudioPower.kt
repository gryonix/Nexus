package com.skaymer.gryonixnexus.catalog.services

import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.ServiceSettings

/** Speaker power switches of the audio players */
object PackagedAudioPower {
    /** Players that can switch the speaker on and off */
    val POWERING: Set<ServiceID> = setOf(ServiceID.RASPOTIFY, ServiceID.SNAPCLIENT, ServiceID.UPMPDCLI, ServiceID.BLUEALSA, ServiceID.ODIO)

    /** A player's power switches; waking is off until chosen */
    fun speakerPower(settings: ServiceSettings): ShairportSyncOptions.SpeakerPower =
        ShairportSyncOptions.speakerPower(settings.powerOptions, false)
}
