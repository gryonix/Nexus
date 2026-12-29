import Citadel
import CryptoKit
import Foundation
import NIOCore
import NIOSSH
import ServerControl

enum PostQuantumKexError: Error {
    case serverRoleUnsupported, malformedReply, weakSecret, badSignature, keySizeTooLarge
}

/// A key encapsulation mechanism that pairs with X25519
protocol HybridKEM {
    associatedtype Secret
    associatedtype Hash: HashFunction
    static var algorithmName: String { get }
    static var ciphertextLength: Int { get }
    static func generate() -> (secret: Secret, publicKey: Data)?
    static func decapsulate(_ ciphertext: Data, with secret: Secret) -> Data?
}

@available(iOS 26.0, macOS 26.0, tvOS 26.0, *)
enum MLKEM768Suite: HybridKEM {
    typealias Hash = SHA256
    static var algorithmName: String { "mlkem768x25519-sha256" }
    static var ciphertextLength: Int { 1088 }

    static func generate() -> (secret: MLKEM768.PrivateKey, publicKey: Data)? {
        guard let key = try? MLKEM768.PrivateKey() else { return nil }
        return (key, key.publicKey.rawRepresentation)
    }

    static func decapsulate(_ ciphertext: Data, with secret: MLKEM768.PrivateKey) -> Data? {
        guard let shared = try? secret.decapsulate(ciphertext) else { return nil }
        return shared.withUnsafeBytes { Data($0) }
    }
}

enum Sntrup761Suite: HybridKEM {
    typealias Hash = SHA512
    static var algorithmName: String { "sntrup761x25519-sha512@openssh.com" }
    static var ciphertextLength: Int { Sntrup761.ciphertextBytes }

    static func generate() -> (secret: Sntrup761.SecretKey, publicKey: Data)? {
        let pair = Sntrup761.generateKeyPair()
        return (pair.secretKey, Data(pair.publicKey))
    }

    static func decapsulate(_ ciphertext: Data, with secret: Sntrup761.SecretKey) -> Data? {
        Sntrup761.decapsulate(ciphertext: Array(ciphertext), secretKey: secret).map { Data($0) }
    }
}

/// Hybrid post-quantum and X25519 key exchange, client side only
struct HybridKeyExchange<KEM: HybridKEM>: NIOSSHKeyExchangeAlgorithmProtocol {
    static var keyExchangeInitMessageId: UInt8 { 30 }
    static var keyExchangeReplyMessageId: UInt8 { 31 }
    static var keyExchangeAlgorithmNames: [Substring] { [Substring(KEM.algorithmName)] }

    static var x25519Length: Int { 32 }

    private let previousSessionIdentifier: ByteBuffer?
    private let secretKey: KEM.Secret?
    private let classicKey = Curve25519.KeyAgreement.PrivateKey()
    private let clientInit: Data

    init(ourRole: SSHConnectionRole, previousSessionIdentifier: ByteBuffer?) {
        let pair = KEM.generate()
        secretKey = pair?.secret
        self.previousSessionIdentifier = previousSessionIdentifier
        clientInit = (pair?.publicKey ?? Data()) + classicKey.publicKey.rawRepresentation
    }

    func initiateKeyExchangeClientSide(allocator: ByteBufferAllocator) -> ByteBuffer {
        var buffer = allocator.buffer(capacity: clientInit.count)
        buffer.writeBytes(clientInit)
        return buffer
    }

    mutating func completeKeyExchangeServerSide(
        clientKeyExchangeMessage message: ByteBuffer,
        serverHostKey: NIOSSHPrivateKey,
        initialExchangeBytes: inout ByteBuffer,
        allocator: ByteBufferAllocator,
        expectedKeySizes: ExpectedKeySizes
    ) throws -> (KeyExchangeResult, NIOSSHKeyExchangeServerReply) {
        throw PostQuantumKexError.serverRoleUnsupported
    }

    mutating func receiveServerKeyExchangePayload(
        serverKeyExchangeMessage: NIOSSHKeyExchangeServerReply,
        initialExchangeBytes: inout ByteBuffer,
        allocator: ByteBufferAllocator,
        expectedKeySizes: ExpectedKeySizes
    ) throws -> KeyExchangeResult {
        let reply = Data(serverKeyExchangeMessage.publicKey.readableBytesView)
        let secret = try combinedSecret(reply: reply)
        var hostKey = allocator.buffer(capacity: 128)
        serverKeyExchangeMessage.hostKey.write(to: &hostKey)
        initialExchangeBytes.writeStringField(hostKey.readableBytesView)
        initialExchangeBytes.writeStringField(clientInit)
        initialExchangeBytes.writeStringField(reply)
        var hasher = KEM.Hash()
        hasher.update(data: initialExchangeBytes.readableBytesView)
        hasher.update(data: Data.stringField(secret))
        let exchangeHash = hasher.finalize()
        guard serverKeyExchangeMessage.hostKey.isValidSignature(serverKeyExchangeMessage.signature, for: exchangeHash)
        else { throw PostQuantumKexError.badSignature }
        let sessionID = sessionIdentifier(for: exchangeHash, allocator: allocator)
        let keys = try derivedKeys(secret: secret, exchangeHash: exchangeHash, sessionID: sessionID,
                                   sizes: expectedKeySizes)
        return KeyExchangeResult(sessionID: sessionID, keys: keys)
    }

    private func combinedSecret(reply: Data) throws -> Data {
        guard let secretKey, reply.count == KEM.ciphertextLength + Self.x25519Length else {
            throw PostQuantumKexError.malformedReply
        }
        let split = reply.startIndex + KEM.ciphertextLength
        guard let quantum = KEM.decapsulate(Data(reply[reply.startIndex..<split]), with: secretKey) else {
            throw PostQuantumKexError.malformedReply
        }
        let peer = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: reply[split...])
        let classic = try classicKey.sharedSecretFromKeyAgreement(with: peer).withUnsafeBytes { Data($0) }
        guard classic.contains(where: { $0 != 0 }) else { throw PostQuantumKexError.weakSecret }
        var hasher = KEM.Hash()
        hasher.update(data: quantum)
        hasher.update(data: classic)
        return Data(hasher.finalize())
    }

    private func sessionIdentifier(for exchangeHash: KEM.Hash.Digest, allocator: ByteBufferAllocator) -> ByteBuffer {
        if let previousSessionIdentifier { return previousSessionIdentifier }
        var buffer = allocator.buffer(capacity: KEM.Hash.Digest.byteCount)
        buffer.writeContiguousBytes(exchangeHash)
        return buffer
    }

    private func derivedKeys(secret: Data, exchangeHash: KEM.Hash.Digest, sessionID: ByteBuffer,
                             sizes: ExpectedKeySizes) throws -> NIOSSHSessionKeys {
        let limit = KEM.Hash.Digest.byteCount
        guard max(sizes.ivSize, sizes.encryptionKeySize, sizes.macKeySize) <= limit else {
            throw PostQuantumKexError.keySizeTooLarge
        }
        func derive(_ letter: UInt8, _ length: Int) -> [UInt8] {
            var hasher = KEM.Hash()
            hasher.update(data: Data.stringField(secret))
            exchangeHash.withUnsafeBytes { hasher.update(bufferPointer: $0) }
            hasher.update(data: [letter])
            hasher.update(data: sessionID.readableBytesView)
            return Array(hasher.finalize().prefix(length))
        }
        return NIOSSHSessionKeys(
            initialInboundIV: derive(UInt8(ascii: "B"), sizes.ivSize),
            initialOutboundIV: derive(UInt8(ascii: "A"), sizes.ivSize),
            inboundEncryptionKey: SymmetricKey(data: derive(UInt8(ascii: "D"), sizes.encryptionKeySize)),
            outboundEncryptionKey: SymmetricKey(data: derive(UInt8(ascii: "C"), sizes.encryptionKeySize)),
            inboundMACKey: SymmetricKey(data: derive(UInt8(ascii: "F"), sizes.macKeySize)),
            outboundMACKey: SymmetricKey(data: derive(UInt8(ascii: "E"), sizes.macKeySize)))
    }
}

private extension ByteBuffer {
    mutating func writeStringField<Bytes: Collection>(_ bytes: Bytes) where Bytes.Element == UInt8 {
        writeInteger(UInt32(bytes.count))
        writeBytes(bytes)
    }
}

private extension Data {
    static func stringField(_ bytes: Data) -> Data {
        var length = UInt32(bytes.count).bigEndian
        return Data(bytes: &length, count: 4) + bytes
    }
}

/// Offers the post-quantum key exchange ahead of the classical ones
public enum PostQuantumKex {
    public static let mlkem768x25519 = "mlkem768x25519-sha256"
    public static let sntrup761x25519 = "sntrup761x25519-sha512@openssh.com"

    public static var isAvailable: Bool {
        if #available(iOS 26.0, macOS 26.0, tvOS 26.0, *) { return true }
        return false
    }

    /// Turns the quantum exchanges on or off for these hosts
    public static func setEnabled(_ enabled: Bool, forHosts hosts: [String]) {
        SSHQuantumChoices.setEnabled(enabled, forHosts: hosts)
    }

    public static func isEnabled(forHost host: String) -> Bool {
        SSHQuantumChoices.isEnabled(forHost: host)
    }

    /// Settings with quantum exchanges first, unless opted out
    public static func applied(to settings: SSHClientSettings) -> SSHClientSettings {
        guard isEnabled(forHost: settings.host) else { return settings }
        var result = settings
        prefer(in: &result.algorithms)
        return result
    }

    public static func prefer(in algorithms: inout SSHAlgorithms) {
        guard algorithms.keyExchangeAlgorithms == nil else { return }
        let quantum = quantumAlgorithms()
        let classical = SSHClientConfiguration(userAuthDelegate: NoUserAuth(),
                                               serverAuthDelegate: NoServerAuth()).keyExchangeAlgorithms
        let order = quantum + classical
        guard let candidate = replacement(order, as: type(of: algorithms.keyExchangeAlgorithms)),
              case .replace(let stored)? = candidate,
              stored.count == order.count,
              zip(stored, order).allSatisfy({ $0 == $1 }) else { return }
        algorithms.keyExchangeAlgorithms = candidate
    }

    /// Builds Citadel's replace case, whose generic bound would warn
    private static func replacement<Target>(_ order: [NIOSSHKeyExchangeAlgorithmProtocol.Type],
                                            as: Target.Type) -> Target? {
        guard MemoryLayout<ReplacementLayout>.size == MemoryLayout<Target>.size,
              MemoryLayout<ReplacementLayout>.stride == MemoryLayout<Target>.stride else { return nil }
        return unsafeBitCast(ReplacementLayout.replace(with: order), to: Target.self)
    }

    private static func quantumAlgorithms() -> [NIOSSHKeyExchangeAlgorithmProtocol.Type] {
        if #available(iOS 26.0, macOS 26.0, tvOS 26.0, *) {
            return [HybridKeyExchange<MLKEM768Suite>.self, HybridKeyExchange<Sntrup761Suite>.self]
        }
        return [HybridKeyExchange<Sntrup761Suite>.self]
    }
}

/// Mirrors Citadel's modification enum, whose generic bound warns
private enum ReplacementLayout {
    case replace(with: [NIOSSHKeyExchangeAlgorithmProtocol.Type])
    case add([NIOSSHKeyExchangeAlgorithmProtocol.Type])
}

private struct NoUserAuth: NIOSSHClientUserAuthenticationDelegate {
    func nextAuthenticationType(availableMethods: NIOSSHAvailableUserAuthenticationMethods,
                                nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>) {
        nextChallengePromise.succeed(nil)
    }
}

private struct NoServerAuth: NIOSSHClientServerAuthenticationDelegate {
    func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        validationCompletePromise.succeed(())
    }
}
