package com.skaymer.gryonixnexus.app.ui

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import java.io.File
import java.net.URI
import java.security.MessageDigest
import java.text.Normalizer

/** A device name as AdGuard Home's ClientID */
internal object DohClientId {
    private const val MAX_LENGTH = 63

    fun from(name: String): String? {
        val plain = Normalizer.normalize(name, Normalizer.Form.NFD).lowercase()
        val id = StringBuilder()
        for (char in plain) {
            when {
                char in 'a'..'z' || char in '0'..'9' -> id.append(char)
                Character.getType(char) == Character.NON_SPACING_MARK.toInt() -> Unit
                id.isNotEmpty() && id.last() != '-' -> id.append('-')
            }
        }
        val trimmed = id.toString().trimEnd('-').take(MAX_LENGTH).trimEnd('-')
        return trimmed.ifEmpty { null }
    }

    /** The secret address with the device name appended */
    fun url(base: String, device: String): String {
        val id = from(device) ?: return base
        return "${base.trimEnd('/')}/$id"
    }
}

/** An Apple profile sending a device's DNS to DoH */
internal object DohProfile {
    fun mobileconfig(url: String, serverName: String): String? {
        val parsed = runCatching { URI(url) }.getOrNull() ?: return null
        if (parsed.scheme != "https" || parsed.host.isNullOrEmpty()) return null
        val digest = sha256Hex(url)
        val suffix = digest.take(12)
        val name = escaped("$serverName DNS")
        val dns = "<dict><key>DNSSettings</key><dict><key>DNSProtocol</key><string>HTTPS</string>" +
            "<key>ServerURL</key><string>${escaped(url)}</string></dict>" +
            "<key>PayloadDisplayName</key><string>$name</string>" +
            "<key>PayloadIdentifier</key><string>app.gryonixnexus.doh.$suffix.dns</string>" +
            "<key>PayloadType</key><string>com.apple.dnsSettings.managed</string>" +
            "<key>PayloadUUID</key><string>${uuid(digest, "dns")}</string>" +
            "<key>PayloadVersion</key><integer>1</integer></dict>"
        return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" +
            "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n" +
            "<plist version=\"1.0\"><dict><key>PayloadContent</key><array>$dns</array>" +
            "<key>PayloadDisplayName</key><string>$name</string>" +
            "<key>PayloadIdentifier</key><string>app.gryonixnexus.doh.$suffix</string>" +
            "<key>PayloadScope</key><string>System</string>" +
            "<key>PayloadType</key><string>Configuration</string>" +
            "<key>PayloadUUID</key><string>${uuid(digest, "profile")}</string>" +
            "<key>PayloadVersion</key><integer>1</integer></dict></plist>\n"
    }

    private fun uuid(digest: String, salt: String): String {
        val hash = sha256Hex(digest + salt).uppercase()
        return listOf(hash.substring(0, 8), hash.substring(8, 12), hash.substring(12, 16),
            hash.substring(16, 20), hash.substring(20, 32)).joinToString("-")
    }

    private fun sha256Hex(text: String): String =
        MessageDigest.getInstance("SHA-256").digest(text.toByteArray()).joinToString("") { "%02x".format(it) }

    private fun escaped(text: String): String =
        text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
}

/** Sends the profile file to any app that takes it */
internal fun shareDohProfile(context: Context, url: String, serverName: String) {
    val profile = DohProfile.mobileconfig(url, serverName) ?: return
    val folder = File(context.cacheDir, "shared").apply { mkdirs() }
    val file = File(folder, "${serverName.replace('/', '-')}-dns.mobileconfig").apply { writeText(profile) }
    val uri = FileProvider.getUriForFile(context, "${context.packageName}.files", file)
    val send = Intent(Intent.ACTION_SEND)
        .setType("application/x-apple-aspen-config")
        .putExtra(Intent.EXTRA_STREAM, uri)
        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    context.startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
}
