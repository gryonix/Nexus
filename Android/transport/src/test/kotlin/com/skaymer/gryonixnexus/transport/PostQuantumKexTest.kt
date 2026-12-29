package com.skaymer.gryonixnexus.transport

import java.security.SecureRandom
import net.schmizz.sshj.DefaultConfig
import net.schmizz.sshj.SSHClient
import net.schmizz.sshj.common.Buffer
import net.schmizz.sshj.transport.verification.PromiscuousVerifier
import org.bouncycastle.pqc.crypto.mlkem.MLKEMGenerator
import org.bouncycastle.pqc.crypto.mlkem.MLKEMPublicKeyParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeKEMGenerator
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimePublicKeyParameters
import org.bouncycastle.pqc.crypto.mlkem.MLKEMParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeParameters
import org.junit.jupiter.api.Assumptions.assumeTrue
import org.junit.jupiter.api.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFails
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class PostQuantumKexTest {
    private val random = SecureRandom()

    @Test
    fun secretIsWrittenAsPlainStringNotMpint() {
        val highBit = ByteArray(32) { 0xF0.toByte() }
        val leadingZero = ByteArray(32) { if (it == 0) 0 else 7 }
        for (raw in listOf(highBit, leadingZero)) {
            val written = Buffer.PlainBuffer().putMPInt(StringEncodedSecret(raw))
            val expected = Buffer.PlainBuffer().putString(raw)
            assertContentEquals(expected.compactData, written.compactData)
        }
    }

    @Test
    fun mlkemSecretsMatchAndSizesAreWhatOpenSshExpects() {
        val pair = MlKem768.newKeyPair(random)
        assertEquals(1184, pair.publicKey.size)
        val key = MLKEMPublicKeyParameters(MLKEMParameters.ml_kem_768, pair.publicKey)
        val sent = MLKEMGenerator(random).generateEncapsulated(key)
        assertEquals(MlKem768.ciphertextLength, sent.encapsulation.size)
        assertContentEquals(sent.secret, pair.decapsulate(sent.encapsulation))
    }

    @Test
    fun sntrupSecretsMatchAndSizesAreWhatOpenSshExpects() {
        val pair = Sntrup761.newKeyPair(random)
        assertEquals(1158, pair.publicKey.size)
        val key = SNTRUPrimePublicKeyParameters(SNTRUPrimeParameters.sntrup761, pair.publicKey)
        val sent = SNTRUPrimeKEMGenerator(random).generateEncapsulated(key)
        assertEquals(Sntrup761.ciphertextLength, sent.encapsulation.size)
        assertContentEquals(sent.secret, pair.decapsulate(sent.encapsulation))
    }

    @Test
    fun clientsOfferQuantumResistantAlgorithmsFirst() {
        val names = SSHClients.create().transport.config.keyExchangeFactories.map { it.name }
        assertEquals(PostQuantumKex.MLKEM768_X25519, names[0])
        assertEquals(PostQuantumKex.SNTRUP761_X25519, names[1])
        assertTrue(names.contains("curve25519-sha256"))
    }

    @Test
    fun aHostThatOptedOutKeepsTheClassicalExchanges() {
        com.skaymer.gryonixnexus.servercontrol.SshQuantumChoices.setEnabled(false, listOf("optout.example"))
        try {
            val names = SSHClients.create(host = "OptOut.example").transport.config.keyExchangeFactories.map { it.name }
            assertFalse(names.any { it == PostQuantumKex.MLKEM768_X25519 || it == PostQuantumKex.SNTRUP761_X25519 })
            assertTrue(names.contains("curve25519-sha256"))
            val others = SSHClients.create(host = "other.example").transport.config.keyExchangeFactories.map { it.name }
            assertEquals(PostQuantumKex.MLKEM768_X25519, others[0])
        } finally {
            com.skaymer.gryonixnexus.servercontrol.SshQuantumChoices.setEnabled(true, listOf("optout.example"))
        }
    }

    @Test
    fun mlkemHandshakeWorksAgainstOpenSsh() = handshake(PostQuantumKex.MLKEM768_X25519)

    @Test
    fun sntrupHandshakeWorksAgainstOpenSsh() = handshake(PostQuantumKex.SNTRUP761_X25519)

    @Test
    fun manyHandshakesCoverEverySecretShape() = handshake(PostQuantumKex.MLKEM768_X25519, attempts = 300)

    @Test
    fun theConnectionSurvivesBeingRekeyedOverAndOver() {
        assumeTrue(LocalOpenSshd.supports(PostQuantumKex.MLKEM768_X25519))
        LocalOpenSshd(PostQuantumKex.MLKEM768_X25519, rekeyLimit = "64K").start().use { server ->
            val client = connected(server)
            val received = client.startSession().use { session ->
                val command = session.exec("head -c 4000000 /dev/zero")
                val size = command.inputStream.readBytes().size
                command.join()
                size
            }
            client.disconnect()
            assertEquals(4_000_000, received, server.log)
            assertTrue(server.log.contains("rekey"), server.log)
        }
    }

    @Test
    fun classicalHandshakeStillWorksAgainstOpenSsh() = handshake("curve25519-sha256", supported = "curve25519-sha256")

    @Test
    fun clientWithoutHybridsCannotReachAQuantumOnlyServer() {
        assumeTrue(LocalOpenSshd.supports(PostQuantumKex.MLKEM768_X25519))
        LocalOpenSshd(PostQuantumKex.MLKEM768_X25519).start().use { server ->
            val client = SSHClient(DefaultConfig())
            client.addHostKeyVerifier(PromiscuousVerifier())
            assertFails { client.connect("127.0.0.1", server.port) }
            runCatching { client.disconnect() }
        }
    }

    private fun handshake(algorithm: String, supported: String = algorithm, attempts: Int = 1) {
        assumeTrue(LocalOpenSshd.supports(supported))
        LocalOpenSshd(algorithm).start().use { server ->
            repeat(attempts) { assertEquals("quantum-safe", echoThrough(server), server.log) }
        }
    }

    private fun connected(server: LocalOpenSshd): SSHClient {
        val client = SSHClients.create(timeoutMs = 10_000)
        client.addHostKeyVerifier(PromiscuousVerifier())
        client.connect("127.0.0.1", server.port)
        client.authPublickey(System.getProperty("user.name"), client.loadKeys(server.clientKey.path))
        return client
    }

    private fun echoThrough(server: LocalOpenSshd): String {
        val client = connected(server)
        val output = client.startSession().use { session ->
            val command = session.exec("echo quantum-safe")
            command.join()
            command.inputStream.bufferedReader().readText().trim()
        }
        client.disconnect()
        return output
    }
}
