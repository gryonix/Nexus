package com.skaymer.gryonixnexus.app.secrets

import com.skaymer.gryonixnexus.servercontrol.SharedCertificate
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.junit.jupiter.api.Test
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.time.Instant

class HomeSitesAuthorityTest {
    private fun parse(pem: String) =
        CertificateFactory.getInstance("X.509").generateCertificate(pem.byteInputStream()) as X509Certificate

    @Test
    fun theRootIsMadeOnceAndSignsAnIntermediateForTheDomains() {
        val store = InMemorySecretStore()
        val authority = HomeSitesAuthority(store)
        val root = authority.root()
        assertEquals(root.certificatePEM, HomeSitesAuthority(store).root().certificatePEM)

        val issued = authority.intermediate("orion", listOf("Home.Example.net"), root)
        val rootCert = parse(root.certificatePEM)
        val inter = parse(issued.certificatePEM)
        rootCert.verify(rootCert.publicKey)
        inter.verify(rootCert.publicKey)
        assertEquals(0, inter.basicConstraints)
        assertTrue(issued.keyPEM.startsWith("-----BEGIN PRIVATE KEY-----"))
        assertTrue(HomeSitesAuthority.isCurrent(issued.certificatePEM, listOf("home.example.net")))
        assertFalse(HomeSitesAuthority.isCurrent(issued.certificatePEM, listOf("other.example.net")))
        val late = Instant.now().plusSeconds(SharedCertificate.INTERMEDIATE_LIFETIME_SECONDS)
        assertFalse(HomeSitesAuthority.isCurrent(issued.certificatePEM, listOf("home.example.net"), late))
    }
}
