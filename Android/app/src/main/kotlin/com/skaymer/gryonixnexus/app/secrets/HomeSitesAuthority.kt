package com.skaymer.gryonixnexus.app.secrets

import com.skaymer.gryonixnexus.servercontrol.SharedCertificate
import java.math.BigInteger
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.PrivateKey
import java.security.SecureRandom
import java.security.Signature
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.security.spec.PKCS8EncodedKeySpec
import java.time.Instant
import java.util.Base64

/** The home-sites root; its key stays on this device */
class HomeSitesAuthority(private val secrets: SecretStore) {
    data class Root(val certificatePEM: String, val key: ByteArray)

    data class Intermediate(val certificatePEM: String, val keyPEM: String)

    /** The stored root, made on first use */
    fun root(): Root = existingRoot() ?: makeRoot().also { save(it) }

    /** The stored root: key line, then the PEM */
    fun existingRoot(): Root? = runCatching {
        val text = secrets.string(ACCOUNT) ?: return null
        val key = Base64.getDecoder().decode(text.substringBefore('\n'))
        Root(text.substringAfter('\n'), key).takeIf { SharedCertificate.summary(it.certificatePEM) != null }
    }.getOrNull()

    private fun save(root: Root) =
        secrets.setString(ACCOUNT, Base64.getEncoder().encodeToString(root.key) + "\n" + root.certificatePEM)

    private fun makeRoot(now: Instant = Instant.now()): Root {
        val pair = newKeyPair()
        val point = point(pair.public as ECPublicKey)
        val fields = SharedCertificate.Fields(
            serial = randomSerial(), issuer = SharedCertificate.ROOT_NAME, subject = SharedCertificate.ROOT_NAME,
            notBefore = now.minusSeconds(3600), notAfter = now.plusSeconds(SharedCertificate.ROOT_LIFETIME_SECONDS),
            publicKey = point, issuerPublicKey = point, permittedNames = emptyList(),
        )
        return Root(SharedCertificate.pem(signed(fields, pair.private)), pair.private.encoded)
    }

    /** A fresh intermediate for one server and its domains */
    fun intermediate(serverName: String, domains: List<String>, root: Root, now: Instant = Instant.now()): Intermediate {
        val rootKey = KeyFactory.getInstance("EC").generatePrivate(PKCS8EncodedKeySpec(root.key))
        val rootPoint = requireNotNull(SharedCertificate.summary(root.certificatePEM)) { "root" }.publicKey
        val pair = newKeyPair()
        val fields = SharedCertificate.Fields(
            serial = randomSerial(), issuer = SharedCertificate.ROOT_NAME, subject = "$serverName home sites",
            notBefore = now.minusSeconds(3600),
            notAfter = now.plusSeconds(SharedCertificate.INTERMEDIATE_LIFETIME_SECONDS),
            publicKey = point(pair.public as ECPublicKey), issuerPublicKey = rootPoint,
            permittedNames = SharedCertificate.permittedNames(domains),
        )
        val keyPEM = SharedCertificate.pem(pair.private.encoded, "PRIVATE KEY")
        return Intermediate(SharedCertificate.pem(signed(fields, rootKey)), keyPEM)
    }

    companion object {
        private const val ACCOUNT = "homesites.root"

        /** Whether the server's intermediate still serves these domains */
        fun isCurrent(intermediatePEM: String, domains: List<String>, now: Instant = Instant.now()): Boolean {
            val summary = SharedCertificate.summary(intermediatePEM) ?: return false
            val left = summary.notAfter.epochSecond - now.epochSecond
            return left > SharedCertificate.RENEWAL_MARGIN_SECONDS &&
                summary.permittedNames.toSet() == SharedCertificate.permittedNames(domains).toSet()
        }

        private fun newKeyPair() =
            KeyPairGenerator.getInstance("EC").apply { initialize(ECGenParameterSpec("secp256r1")) }.generateKeyPair()

        /** Uncompressed point: 04, then 32-byte X and Y */
        fun point(key: ECPublicKey): ByteArray =
            byteArrayOf(4) + fixed(key.w.affineX) + fixed(key.w.affineY)

        private fun fixed(value: BigInteger): ByteArray {
            val bytes = value.toByteArray().dropWhile { it == 0.toByte() }.toByteArray()
            return ByteArray(32 - bytes.size) + bytes
        }

        private fun signed(fields: SharedCertificate.Fields, key: PrivateKey): ByteArray {
            val tbs = SharedCertificate.tbs(fields)
            val signature = Signature.getInstance("SHA256withECDSA").apply { initSign(key); update(tbs) }.sign()
            return SharedCertificate.certificate(tbs, signature)
        }

        private fun randomSerial(): ByteArray {
            val bytes = ByteArray(16).also { SecureRandom().nextBytes(it) }
            bytes[0] = ((bytes[0].toInt() and 0x7F) or 0x01).toByte()
            return bytes
        }
    }
}
