package com.skaymer.gryonixnexus.catalog

/** Builds a service's web-admin address from its site address */
object ServiceAdmin {
    fun url(site: String?, path: String?): String? {
        if (site == null || path == null) return null
        return site.trimEnd('/') + path
    }
}
