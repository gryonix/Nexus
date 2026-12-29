package com.skaymer.gryonixnexus.servercontrol

import java.security.MessageDigest
import java.time.Instant
import java.time.ZoneOffset
import java.util.Base64

/** X.509 for the home-sites authority: root and per-server intermediates */
object SharedCertificate {
    /** What one certificate says about itself */
    data class Fields(
        val serial: ByteArray,
        val issuer: String,
        val subject: String,
        val notBefore: Instant,
        val notAfter: Instant,
        /** Uncompressed P-256 point, 65 bytes */
        val publicKey: ByteArray,
        val issuerPublicKey: ByteArray,
        /** Empty for the root; DNS suffixes the intermediate may sign */
        val permittedNames: List<String>,
    ) {
        val isRoot: Boolean get() = publicKey.contentEquals(issuerPublicKey)
    }

    /** Expiry and permitted names, read back from a certificate */
    data class Summary(val notAfter: Instant, val permittedNames: List<String>, val publicKey: ByteArray)

    const val ROOT_NAME = "Nexus Home Sites"
    const val ROOT_LIFETIME_SECONDS = 20L * 365 * 86400
    const val INTERMEDIATE_LIFETIME_SECONDS = 5L * 365 * 86400
    /** Renewed once less than this is left */
    const val RENEWAL_MARGIN_SECONDS = 365L * 86400

    /** The part the issuer signs */
    fun tbs(fields: Fields): ByteArray {
        val validity = Der.sequence(Der.time(fields.notBefore), Der.time(fields.notAfter))
        return Der.sequence(
            Der.tlv(0xA0, Der.integer(byteArrayOf(2))),
            Der.integer(fields.serial),
            signatureAlgorithm,
            name(fields.issuer),
            validity,
            name(fields.subject),
            subjectPublicKeyInfo(fields.publicKey),
            Der.tlv(0xA3, Der.sequence(*extensions(fields).toTypedArray())),
        )
    }

    /** The finished certificate from its signed part */
    fun certificate(tbs: ByteArray, signature: ByteArray): ByteArray =
        Der.sequence(tbs, signatureAlgorithm, Der.bitString(signature))

    fun pem(der: ByteArray, label: String = "CERTIFICATE"): String {
        val body = Base64.getMimeEncoder(64, "\n".toByteArray()).encodeToString(der)
        return "-----BEGIN $label-----\n$body\n-----END $label-----\n"
    }

    fun der(pem: String): ByteArray? {
        val body = pem.lines().filterNot { it.startsWith("-----") }.joinToString("").trim()
        return runCatching { Base64.getDecoder().decode(body) }.getOrNull()?.takeIf { it.isNotEmpty() }
    }

    fun keyIdentifier(publicKey: ByteArray): ByteArray = MessageDigest.getInstance("SHA-1").digest(publicKey)

    /** Suffixes an intermediate for these domains may sign */
    fun permittedNames(domains: List<String>): List<String> {
        val names = mutableListOf("local")
        for (domain in domains.map { it.trim().lowercase() }) {
            if (domain.isNotEmpty() && domain !in names && isHostname(domain)) names += domain
        }
        return names
    }

    private fun isHostname(text: String): Boolean =
        !text.startsWith(".") && !text.endsWith(".") && text.all { it.code < 128 && (it.isLetterOrDigit() || it == '-' || it == '.') }

    private val signatureAlgorithm = Der.sequence(Der.oid("1.2.840.10045.4.3.2"))

    private fun name(commonName: String): ByteArray {
        val attribute = Der.sequence(Der.oid("2.5.4.3"), Der.tlv(0x0C, commonName.toByteArray(Charsets.UTF_8)))
        return Der.sequence(Der.tlv(0x31, attribute))
    }

    private fun subjectPublicKeyInfo(publicKey: ByteArray): ByteArray {
        val algorithm = Der.sequence(Der.oid("1.2.840.10045.2.1"), Der.oid("1.2.840.10045.3.1.7"))
        return Der.sequence(algorithm, Der.bitString(publicKey))
    }

    private fun extensions(fields: Fields): List<ByteArray> {
        val basic = if (fields.isRoot) Der.sequence(Der.boolean(true))
        else Der.sequence(Der.boolean(true), Der.integer(byteArrayOf(0)))
        val list = mutableListOf(
            Der.extension("2.5.29.19", critical = true, value = basic),
            Der.extension("2.5.29.15", critical = true, value = byteArrayOf(0x03, 0x02, 0x01, 0x06)),
            Der.extension("2.5.29.14", critical = false, value = Der.tlv(0x04, keyIdentifier(fields.publicKey))),
        )
        if (!fields.isRoot) {
            val authority = Der.sequence(Der.tlv(0x80, keyIdentifier(fields.issuerPublicKey)))
            list += Der.extension("2.5.29.35", critical = false, value = authority)
            val subtrees = fields.permittedNames.map { Der.sequence(Der.tlv(0x82, it.toByteArray(Charsets.US_ASCII))) }
            val constraints = Der.sequence(Der.tlv(0xA0, subtrees.fold(ByteArray(0)) { acc, b -> acc + b }))
            list += Der.extension("2.5.29.30", critical = true, value = constraints)
        }
        return list
    }

    fun summary(pem: String): Summary? {
        val certificate = der(pem)?.let { Der.Node.parse(it) } ?: return null
        val tbs = certificate.children.firstOrNull()?.takeIf { it.children.size >= 7 } ?: return null
        val offset = if (tbs.children[0].tag == 0xA0) 1 else 0
        val validity = tbs.children.getOrNull(offset + 3)?.takeIf { it.children.size == 2 } ?: return null
        val notAfter = Der.date(validity.children[1]) ?: return null
        val key = tbs.children.getOrNull(offset + 5)?.children?.getOrNull(1)?.takeIf { it.content.size > 1 } ?: return null
        val names = permittedNamesIn(tbs.children.last())
        return Summary(notAfter, names, key.content.copyOfRange(1, key.content.size))
    }

    private fun permittedNamesIn(extensions: Der.Node): List<String> {
        val all = extensions.children.firstOrNull()?.children ?: return emptyList()
        val oid = Der.oidContent("2.5.29.30")
        val constraints = all.firstOrNull { it.children.firstOrNull()?.content?.contentEquals(oid) == true } ?: return emptyList()
        val inner = constraints.children.lastOrNull()?.let { Der.Node.parse(it.content) } ?: return emptyList()
        val permitted = inner.children.firstOrNull { it.tag == 0xA0 } ?: return emptyList()
        return Der.Node.parseAll(permitted.content)
            .mapNotNull { subtree -> subtree.children.firstOrNull { it.tag == 0x82 } }
            .map { String(it.content, Charsets.US_ASCII) }
    }
}

/** The DER encoder and reader the certificates need */
internal object Der {
    fun tlv(tag: Int, content: ByteArray): ByteArray = byteArrayOf(tag.toByte()) + length(content.size) + content

    fun length(count: Int): ByteArray {
        if (count < 0x80) return byteArrayOf(count.toByte())
        val bytes = mutableListOf<Byte>()
        var rest = count
        while (rest > 0) {
            bytes.add(0, (rest and 0xFF).toByte())
            rest = rest shr 8
        }
        return byteArrayOf((0x80 or bytes.size).toByte()) + bytes.toByteArray()
    }

    fun sequence(vararg parts: ByteArray): ByteArray = tlv(0x30, parts.fold(ByteArray(0)) { acc, b -> acc + b })
    fun boolean(value: Boolean): ByteArray = tlv(0x01, byteArrayOf(if (value) 0xFF.toByte() else 0))
    fun bitString(bytes: ByteArray): ByteArray = tlv(0x03, byteArrayOf(0) + bytes)

    fun integer(bytes: ByteArray): ByteArray {
        var trimmed = bytes.dropWhile { it == 0.toByte() }.toByteArray()
        if (trimmed.isEmpty()) trimmed = byteArrayOf(0)
        if (trimmed[0].toInt() and 0x80 != 0) trimmed = byteArrayOf(0) + trimmed
        return tlv(0x02, trimmed)
    }

    fun oidContent(dotted: String): ByteArray {
        val parts = dotted.split('.').map { it.toLong() }
        val out = mutableListOf((parts[0] * 40 + parts[1]).toByte())
        for (part in parts.drop(2)) {
            var value = part
            val chunk = mutableListOf((value and 0x7F).toByte())
            value = value shr 7
            while (value > 0) {
                chunk.add(0, ((value and 0x7F) or 0x80).toByte())
                value = value shr 7
            }
            out += chunk
        }
        return out.toByteArray()
    }

    fun oid(dotted: String): ByteArray = tlv(0x06, oidContent(dotted))

    fun extension(id: String, critical: Boolean, value: ByteArray): ByteArray =
        if (critical) sequence(oid(id), boolean(true), tlv(0x04, value)) else sequence(oid(id), tlv(0x04, value))

    /** UTCTime inside its range, GeneralizedTime outside */
    fun time(instant: Instant): ByteArray {
        val t = instant.atZone(ZoneOffset.UTC)
        val rest = "%02d%02d%02d%02d%02d".format(t.monthValue, t.dayOfMonth, t.hour, t.minute, t.second)
        return if (t.year in 1950..2049) tlv(0x17, "%02d%sZ".format(t.year % 100, rest).toByteArray())
        else tlv(0x18, "%04d%sZ".format(t.year, rest).toByteArray())
    }

    fun date(node: Node): Instant? {
        val text = String(node.content, Charsets.US_ASCII)
        if (!text.endsWith("Z")) return null
        val digits = text.dropLast(1)
        val yearLength = if (node.tag == 0x17) 2 else 4
        if (digits.length != yearLength + 10) return null
        var year = digits.take(yearLength).toIntOrNull() ?: return null
        if (node.tag == 0x17) year += if (year < 50) 2000 else 1900
        val pairs = (yearLength until digits.length step 2).map { digits.substring(it, it + 2).toInt() }
        return java.time.LocalDateTime.of(year, pairs[0], pairs[1], pairs[2], pairs[3], pairs[4]).toInstant(ZoneOffset.UTC)
    }

    /** One parsed element; constructed ones carry children */
    class Node(val tag: Int, val content: ByteArray, val children: List<Node>) {
        companion object {
            fun parse(bytes: ByteArray): Node? = read(bytes, 0)?.takeIf { it.second == bytes.size }?.first

            fun parseAll(bytes: ByteArray): List<Node> {
                val nodes = mutableListOf<Node>()
                var offset = 0
                while (offset < bytes.size) {
                    val (node, used) = read(bytes, offset) ?: break
                    nodes += node
                    offset += used
                }
                return nodes
            }

            private fun read(bytes: ByteArray, start: Int): Pair<Node, Int>? {
                if (bytes.size - start < 2) return null
                val tag = bytes[start].toInt() and 0xFF
                var index = start + 1
                var count = bytes[index].toInt() and 0xFF
                index++
                if (count and 0x80 != 0) {
                    val width = count and 0x7F
                    if (width > 4 || bytes.size - index < width) return null
                    count = (0 until width).fold(0) { acc, i -> (acc shl 8) or (bytes[index + i].toInt() and 0xFF) }
                    index += width
                }
                if (bytes.size - index < count) return null
                val content = bytes.copyOfRange(index, index + count)
                val children = if (tag and 0x20 != 0) parseAll(content) else emptyList()
                return Node(tag, content, children) to (index - start + count)
            }
        }
    }
}
