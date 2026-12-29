package com.skaymer.gryonixnexus.app

import android.app.Activity
import android.app.Instrumentation
import android.os.Bundle
import com.skaymer.gryonixnexus.app.vpn.Tun2Socks
import xraybridge.Xraybridge

/** Loads each native VPN core and calls one harmless function */
class NativeLoadInstrumentation : Instrumentation() {
    private val checks = listOf<Pair<String, () -> String>>(
        "xrayLoadsAndAnswersVersion" to { Xraybridge.version().also { check(it.isNotBlank()) { "empty version" } } },
        "hevLoadsAndCountsNothing" to {
            val stats = Tun2Socks.TProxyGetStats()
            check(stats.size == 4) { "stats size ${stats.size}" }
            stats.joinToString()
        },
        "wireguardGoLoads" to { System.loadLibrary("wg-go"); "loaded" },
    )

    override fun onCreate(arguments: Bundle?) {
        super.onCreate(arguments)
        start()
    }

    override fun onStart() {
        var failed = 0
        checks.forEachIndexed { index, (name, body) ->
            val base = Bundle().apply {
                putString("class", this@NativeLoadInstrumentation.javaClass.name)
                putString("test", name)
                putInt("numtests", checks.size)
                putInt("current", index + 1)
                putString("id", "NativeLoad")
            }
            sendStatus(1, Bundle(base))
            val outcome = runCatching { body() }
            val result = Bundle(base)
            if (outcome.isSuccess) {
                result.putString("stream", "$name: ${outcome.getOrNull()}\n")
                sendStatus(0, result)
            } else {
                failed++
                val error = outcome.exceptionOrNull()
                result.putString("stack", error?.stackTraceToString())
                result.putString("stream", "$name failed: $error\n")
                sendStatus(-2, result)
            }
        }
        finish(Activity.RESULT_OK, Bundle().apply { putString("stream", "\nfailed: $failed\n") })
    }
}
