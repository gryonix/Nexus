package com.skaymer.gryonixnexus.servercontrol

import java.security.KeyPairGenerator
import java.security.Signature
import java.security.cert.CertificateFactory
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.time.Instant
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

class SharedCertificateTest {
    private val start = Instant.ofEpochSecond(1_796_428_800)

    /** The same bytes the Swift builder is pinned to */
    @Test
    fun theSignedPartMatchesSwift() {
        val point = byteArrayOf(4) + ByteArray(32) { 0x11 } + ByteArray(32) { 0x22 }
        val issuerPoint = byteArrayOf(4) + ByteArray(32) { 0x33 } + ByteArray(32) { 0x44 }
        val fields = SharedCertificate.Fields(
            serial = byteArrayOf(0x80.toByte(), 0x01), issuer = SharedCertificate.ROOT_NAME, subject = "orion home sites",
            notBefore = start, notAfter = Instant.ofEpochSecond(2_556_144_000),
            publicKey = point, issuerPublicKey = issuerPoint, permittedNames = listOf("local", "example.org"),
        )
        val hex = SharedCertificate.tbs(fields).joinToString("") { "%02x".format(it) }
        assertEquals(PINNED, hex)
    }

    private fun point(key: ECPublicKey): ByteArray {
        fun fixed(value: java.math.BigInteger) = value.toByteArray().takeLast(32).toByteArray().let { ByteArray(32 - it.size) + it }
        return byteArrayOf(4) + fixed(key.w.affineX) + fixed(key.w.affineY)
    }

    @Test
    fun theJavaStackReadsAndVerifiesTheChain() {
        val generator = KeyPairGenerator.getInstance("EC").apply { initialize(ECGenParameterSpec("secp256r1")) }
        val root = generator.generateKeyPair()
        val inter = generator.generateKeyPair()
        fun issue(subject: java.security.KeyPair, names: List<String>): ByteArray {
            val fields = SharedCertificate.Fields(
                ByteArray(16) { 0x5A }, SharedCertificate.ROOT_NAME, if (names.isEmpty()) SharedCertificate.ROOT_NAME else "orion home sites",
                start, start.plusSeconds(SharedCertificate.INTERMEDIATE_LIFETIME_SECONDS),
                point(subject.public as ECPublicKey), point(root.public as ECPublicKey), names,
            )
            val tbs = SharedCertificate.tbs(fields)
            val signature = Signature.getInstance("SHA256withECDSA").apply { initSign(root.private); update(tbs) }.sign()
            return SharedCertificate.certificate(tbs, signature)
        }
        val factory = CertificateFactory.getInstance("X.509")
        val rootCert = factory.generateCertificate(issue(root, emptyList()).inputStream()) as java.security.cert.X509Certificate
        val pem = SharedCertificate.pem(issue(inter, listOf("local", "example.org")))
        val interCert = factory.generateCertificate(SharedCertificate.der(pem)!!.inputStream()) as java.security.cert.X509Certificate
        rootCert.verify(root.public)
        interCert.verify(root.public)
        assertEquals(0, interCert.basicConstraints)
        val summary = SharedCertificate.summary(pem)!!
        assertEquals(listOf("local", "example.org"), summary.permittedNames)
        assertEquals(start.plusSeconds(SharedCertificate.INTERMEDIATE_LIFETIME_SECONDS), summary.notAfter)
    }

    @Test
    fun permittedNamesStartWithLocalAndDropJunk() {
        assertEquals(listOf("local", "home.example.net"), SharedCertificate.permittedNames(listOf("Home.Example.net", "", "local", ".bad")))
    }

    private companion object {
        const val PINNED = "3082015fa0030201020203008001300a06082a8648ce3d040302301b3119301706035504030c104e6578757320486f6d652053697465733020170d3236313230353030303030305a180f32303531303130313030303030305a301b3119301706035504030c106f72696f6e20686f6d652073697465733059301306072a8648ce3d020106082a8648ce3d0301070342000411111111111111111111111111111111111111111111111111111111111111112222222222222222222222222222222222222222222222222222222222222222a3818f30818c30120603551d130101ff040830060101ff020100300e0603551d0f0101ff040403020106301d0603551d0e04160414be7332b866f216f8c4a956bb8c9e687d37330ecd301f0603551d23041830168014cbfafeb24b4be1ea3c8661c50f3619a200e1f1f730260603551d1e0101ff041c301aa018300782056c6f63616c300d820b6578616d706c652e6f7267"
    }
}
