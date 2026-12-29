package com.skaymer.gryonixnexus.transport

import com.hierynomus.sshj.userauth.certificate.Certificate
import java.math.BigInteger
import java.security.SecureRandom
import net.schmizz.sshj.Config
import net.schmizz.sshj.common.Buffer
import net.schmizz.sshj.common.DisconnectReason
import net.schmizz.sshj.common.Factory
import net.schmizz.sshj.common.Message
import net.schmizz.sshj.common.SSHPacket
import net.schmizz.sshj.transport.Transport
import net.schmizz.sshj.transport.TransportException
import net.schmizz.sshj.transport.digest.Digest
import net.schmizz.sshj.transport.digest.SHA256
import net.schmizz.sshj.transport.digest.SHA512
import net.schmizz.sshj.transport.kex.KeyExchange
import net.schmizz.sshj.transport.kex.KeyExchangeBase
import org.bouncycastle.crypto.agreement.X25519Agreement
import org.bouncycastle.crypto.params.X25519PrivateKeyParameters
import org.bouncycastle.crypto.params.X25519PublicKeyParameters
import org.bouncycastle.pqc.crypto.mlkem.MLKEMExtractor
import org.bouncycastle.pqc.crypto.mlkem.MLKEMKeyGenerationParameters
import org.bouncycastle.pqc.crypto.mlkem.MLKEMKeyPairGenerator
import org.bouncycastle.pqc.crypto.mlkem.MLKEMParameters
import org.bouncycastle.pqc.crypto.mlkem.MLKEMPrivateKeyParameters
import org.bouncycastle.pqc.crypto.mlkem.MLKEMPublicKeyParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeKEMExtractor
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeKeyGenerationParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeKeyPairGenerator
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimeParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimePrivateKeyParameters
import org.bouncycastle.pqc.crypto.ntruprime.SNTRUPrimePublicKeyParameters

/** A key encapsulation mechanism that sits next to X25519 */
internal interface Kem {
    val ciphertextLength: Int

    fun newKeyPair(random: SecureRandom): KemKeyPair
}

internal class KemKeyPair(val publicKey: ByteArray, private val extract: (ByteArray) -> ByteArray) {
    fun decapsulate(ciphertext: ByteArray): ByteArray = extract(ciphertext)
}

internal object MlKem768 : Kem {
    override val ciphertextLength = 1088

    override fun newKeyPair(random: SecureRandom): KemKeyPair {
        val generator = MLKEMKeyPairGenerator()
        generator.init(MLKEMKeyGenerationParameters(random, MLKEMParameters.ml_kem_768))
        val pair = generator.generateKeyPair()
        val extractor = MLKEMExtractor(pair.private as MLKEMPrivateKeyParameters)
        return KemKeyPair((pair.public as MLKEMPublicKeyParameters).encoded) { extractor.extractSecret(it) }
    }
}

internal object Sntrup761 : Kem {
    override val ciphertextLength = 1039

    override fun newKeyPair(random: SecureRandom): KemKeyPair {
        val generator = SNTRUPrimeKeyPairGenerator()
        generator.init(SNTRUPrimeKeyGenerationParameters(random, SNTRUPrimeParameters.sntrup761))
        val pair = generator.generateKeyPair()
        val extractor = SNTRUPrimeKEMExtractor(pair.private as SNTRUPrimePrivateKeyParameters)
        return KemKeyPair((pair.public as SNTRUPrimePublicKeyParameters).encoded) { extractor.extractSecret(it) }
    }
}

/** A secret sshj writes as a plain string */
internal class StringEncodedSecret(private val raw: ByteArray) : BigInteger(1, raw) {
    override fun toByteArray(): ByteArray = raw.copyOf()

    override fun toByte(): Byte = toInt().toByte()

    override fun toShort(): Short = toInt().toShort()
}

/** Hybrid KEM and X25519 key exchange, client side */
internal class HybridKemKeyExchange(
    private val kem: Kem,
    digest: Digest,
    private val random: SecureRandom = SecureRandom(),
) : KeyExchangeBase(digest) {
    private var secret: BigInteger = BigInteger.ZERO
    private lateinit var kemPair: KemKeyPair
    private lateinit var x25519: X25519PrivateKeyParameters
    private lateinit var clientInit: ByteArray

    override fun init(transport: Transport, vs: String, vc: String, `is`: ByteArray, ic: ByteArray) {
        super.init(transport, vs, vc, `is`, ic)
        kemPair = kem.newKeyPair(random)
        x25519 = X25519PrivateKeyParameters(random)
        clientInit = kemPair.publicKey + x25519.generatePublicKey().encoded
        transport.write(SSHPacket(Message.KEXDH_INIT).putBytes(clientInit))
    }

    override fun getK(): BigInteger = secret

    override fun next(msg: Message, packet: SSHPacket): Boolean {
        if (msg != Message.KEXDH_31) throw failure("Unexpected packet: $msg")
        val hostKeyBlob = packet.readBytes()
        val reply = packet.readBytes()
        val signature = packet.readBytes()
        hostKey = readHostKey(hostKeyBlob)
        val sharedSecret = combinedSecret(reply)
        secret = StringEncodedSecret(sharedSecret)
        H = exchangeHash(hostKeyBlob, reply, sharedSecret)
        verifySignature(signature)
        return true
    }

    private fun readHostKey(blob: ByteArray) = try {
        Buffer.PlainBuffer(blob).readPublicKey()
    } catch (failure: Buffer.BufferException) {
        throw TransportException(failure)
    }

    private fun combinedSecret(reply: ByteArray): ByteArray {
        val split = kem.ciphertextLength
        if (reply.size != split + X25519_LENGTH) throw failure("Malformed key exchange reply")
        val quantum = kemPair.decapsulate(reply.copyOfRange(0, split))
        val classic = ByteArray(X25519_LENGTH)
        val agreement = X25519Agreement()
        agreement.init(x25519)
        agreement.calculateAgreement(X25519PublicKeyParameters(reply, split), classic, 0)
        return hashOf(quantum, classic)
    }

    private fun exchangeHash(hostKeyBlob: ByteArray, reply: ByteArray, sharedSecret: ByteArray): ByteArray {
        val buffer = initializedBuffer()
            .putString(hostKeyBlob)
            .putString(clientInit)
            .putString(reply)
            .putString(sharedSecret)
        digest.init()
        digest.update(buffer.array(), buffer.rpos(), buffer.available())
        return digest.digest()
    }

    private fun hashOf(vararg parts: ByteArray): ByteArray {
        digest.init()
        parts.forEach { digest.update(it) }
        return digest.digest()
    }

    private fun verifySignature(signatureBlob: ByteArray) {
        if (hostKey is Certificate<*>) throw failure("Host certificates are not supported here")
        val signature = trans.hostKeyAlgorithm.newSignature()
        signature.initVerify(hostKey)
        signature.update(H, 0, H.size)
        if (!signature.verify(signatureBlob)) throw failure("KeyExchange signature verification failed")
    }

    private fun failure(reason: String) = TransportException(DisconnectReason.KEY_EXCHANGE_FAILED, reason)

    private companion object {
        const val X25519_LENGTH = 32
    }
}

internal class HybridKemFactory(
    private val algorithm: String,
    private val kem: Kem,
    private val newDigest: () -> Digest,
) : Factory.Named<KeyExchange> {
    override fun getName(): String = algorithm

    override fun create(): KeyExchange = HybridKemKeyExchange(kem, newDigest())
}

/** Post-quantum key exchanges, offered ahead of the classical ones */
object PostQuantumKex {
    const val MLKEM768_X25519 = "mlkem768x25519-sha256"
    const val SNTRUP761_X25519 = "sntrup761x25519-sha512@openssh.com"

    internal fun factories(): List<Factory.Named<KeyExchange>> = listOf(
        HybridKemFactory(MLKEM768_X25519, MlKem768) { SHA256() },
        HybridKemFactory(SNTRUP761_X25519, Sntrup761) { SHA512() },
    )

    fun applyTo(config: Config) {
        config.keyExchangeFactories = factories() + config.keyExchangeFactories
    }
}
