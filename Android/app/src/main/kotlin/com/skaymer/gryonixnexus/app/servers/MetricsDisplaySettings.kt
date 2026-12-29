package com.skaymer.gryonixnexus.app.servers

import com.skaymer.gryonixnexus.R
import com.skaymer.gryonixnexus.servercontrol.Deployment
import com.skaymer.gryonixnexus.servercontrol.MetricsIndicatorStyle
import com.skaymer.gryonixnexus.servercontrol.ServerCardDensity

object MetricsDisplaySettings {
    const val INDICATOR_STYLE_KEY = "metrics.indicatorStyle"
    const val CARD_DENSITY_KEY = "servers.cardDensity"

    fun raw(style: MetricsIndicatorStyle): String = when (style) {
        MetricsIndicatorStyle.BARS -> "bars"
        MetricsIndicatorStyle.TRACK -> "track"
        MetricsIndicatorStyle.RINGS -> "rings"
        MetricsIndicatorStyle.MINIMAL -> "minimal"
    }

    fun indicatorStyle(stored: String?): MetricsIndicatorStyle =
        MetricsIndicatorStyle.entries.firstOrNull { raw(it) == stored }
            ?: MetricsIndicatorStyle.BARS

    fun cardDensity(stored: String?): CardDensity =
        CardDensity.entries.firstOrNull { it.raw == stored } ?: CardDensity.LARGE

    /** One server's density, else the app setting */
    fun isSmall(deployment: Deployment, appDensity: CardDensity): Boolean =
        when (deployment.cardDensity) {
            ServerCardDensity.SMALL -> true
            ServerCardDensity.LARGE -> false
            null -> appDensity == CardDensity.SMALL
        }
}

/** How much room each server's card takes */
enum class CardDensity(val raw: String, val labelRes: Int) {
    LARGE("large", R.string.card_density_large),
    SMALL("small", R.string.card_density_small),
}
