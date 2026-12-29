import CryptoKit
import Foundation

/// sntrup761 key encapsulation, OpenSSH wire format
enum Sntrup761 {
    static let p = 761
    static let q: Int32 = 4591
    static let w = 286
    static let q12: Int32 = (q - 1) / 2

    static let smallBytes = 191
    static let publicKeyBytes = 1158
    static let roundedBytes = 1007
    static let hashBytes = 32
    static let ciphertextBytes = roundedBytes + hashBytes
    static let sharedSecretBytes = 32

    struct SecretKey {
        fileprivate let f: [Int32]
        fileprivate let ginv: [Int32]
        fileprivate let publicKey: [UInt8]
        fileprivate let rho: [UInt8]
        fileprivate let cache: [UInt8]
    }

    static func generateKeyPair() -> (secretKey: SecretKey, publicKey: [UInt8]) {
        var g: [Int32]
        var ginv: [Int32]
        repeat {
            g = smallRandom()
            ginv = []
        } while !(r3Reciprocal(g, into: &ginv))
        let f = shortRandom()
        let finv = rqReciprocal3(f)
        let h = rqMultiplySmall(finv, g)
        let publicKey = rqEncode(h)
        let rho = (0..<smallBytes).map { _ in UInt8.random(in: 0...255) }
        let cache = hashPrefix(4, publicKey)
        return (SecretKey(f: f, ginv: ginv, publicKey: publicKey, rho: rho, cache: cache), publicKey)
    }

    static func encapsulate(publicKey: [UInt8]) -> (ciphertext: [UInt8], sharedSecret: [UInt8])? {
        guard publicKey.count == publicKeyBytes, let h = rqDecode(publicKey) else { return nil }
        let r = shortRandom()
        let cache = hashPrefix(4, publicKey)
        let (ciphertext, rEncoded) = hide(r: r, h: h, cache: cache)
        return (ciphertext, hashSession(1, rEncoded, ciphertext))
    }

    static func decapsulate(ciphertext: [UInt8], secretKey: SecretKey) -> [UInt8]? {
        guard ciphertext.count == ciphertextBytes, let h = rqDecode(secretKey.publicKey) else { return nil }
        let rounded = roundedDecode(Array(ciphertext[0..<roundedBytes]))
        var r = decrypt(rounded: rounded, f: secretKey.f, ginv: secretKey.ginv)
        let (recomputed, rEncoded) = hide(r: r, h: h, cache: secretKey.cache)
        var diff: UInt8 = 0
        for i in 0..<ciphertextBytes { diff |= recomputed[i] ^ ciphertext[i] }
        let mismatch = UInt8(truncatingIfNeeded: (Int(diff) | -Int(diff)) >> 8) // 0xFF when different
        var chosen = rEncoded
        for i in 0..<smallBytes { chosen[i] ^= mismatch & (rEncoded[i] ^ secretKey.rho[i]) }
        r.removeAll()
        return hashSession(mismatch == 0 ? 1 : 0, chosen, ciphertext)
    }

    // MARK: Encryption and decryption of a short input

    private static func hide(r: [Int32], h: [Int32], cache: [UInt8]) -> (ciphertext: [UInt8], encoded: [UInt8]) {
        let encoded = smallEncode(r)
        let product = rqMultiplySmall(h, r)
        var ciphertext = roundedEncode(product.map { round($0) })
        ciphertext += hashConfirm(encoded, cache: cache)
        return (ciphertext, encoded)
    }

    private static func decrypt(rounded: [Int32], f: [Int32], ginv: [Int32]) -> [Int32] {
        let product = rqMultiplySmall(rounded, f)
        let tripled = product.map { freezeQ(3 * $0) }
        let e = tripled.map { freeze3($0) }
        let ev = r3Multiply(e, ginv)
        var weight: Int32 = 0
        for value in ev { weight += value & 1 }
        let mask: Int32 = Int32(truncatingIfNeeded: (Int(weight) - w) | (w - Int(weight))) >> 31 // -1 if weight != w
        var r = [Int32](repeating: 0, count: p)
        for i in 0..<w { r[i] = ((ev[i] ^ 1) & ~mask) ^ 1 }
        for i in w..<p { r[i] = ev[i] & ~mask }
        return r
    }

    // MARK: Hashing

    private static func hashPrefix(_ prefix: UInt8, _ input: [UInt8]) -> [UInt8] {
        var hasher = SHA512()
        hasher.update(data: [prefix])
        hasher.update(data: input)
        return Array(hasher.finalize().prefix(hashBytes))
    }

    private static func hashConfirm(_ rEncoded: [UInt8], cache: [UInt8]) -> [UInt8] {
        hashPrefix(2, hashPrefix(3, rEncoded) + cache)
    }

    private static func hashSession(_ b: UInt8, _ rEncoded: [UInt8], _ ciphertext: [UInt8]) -> [UInt8] {
        hashPrefix(b, hashPrefix(3, rEncoded) + ciphertext)
    }

    // MARK: Field elements

    @inline(__always) static func freezeQ(_ x: Int32) -> Int32 {
        var r = (x + q12) % q
        r += (r >> 31) & q
        return r - q12
    }

    @inline(__always) static func freeze3(_ x: Int32) -> Int32 {
        var r = (x + 1) % 3
        r += (r >> 31) & 3
        return r - 1
    }

    /// The multiple of 3 nearest to a coefficient
    @inline(__always) private static func round(_ a: Int32) -> Int32 { a - freeze3(a) }

    private static func reciprocalQ(_ a: Int32) -> Int32 {
        var result: Int32 = 1
        var base = a
        var exponent = Int(q) - 2
        while exponent > 0 {
            if exponent & 1 == 1 { result = freezeQ(result * base) }
            base = freezeQ(base * base)
            exponent >>= 1
        }
        return result
    }

    private static func multiplyRing(_ f: [Int32], _ g: [Int32]) -> [Int32] {
        var product = [Int32](repeating: 0, count: 2 * p - 1)
        f.withUnsafeBufferPointer { fp in
            g.withUnsafeBufferPointer { gp in
                product.withUnsafeMutableBufferPointer { out in
                    for i in 0..<p {
                        let fi = fp[i]
                        for j in 0..<p { out[i + j] &+= fi &* gp[j] }
                    }
                    var i = 2 * p - 2
                    while i >= p {
                        out[i - p] &+= out[i]
                        out[i - p + 1] &+= out[i]
                        i -= 1
                    }
                }
            }
        }
        return Array(product[0..<p])
    }

    static func rqMultiplySmall(_ f: [Int32], _ g: [Int32]) -> [Int32] {
        multiplyRing(f, g).map { freezeQ($0) }
    }

    static func r3Multiply(_ f: [Int32], _ g: [Int32]) -> [Int32] {
        multiplyRing(f, g).map { freeze3($0) }
    }

    /// Inverse in R/3; false when the element is not invertible
    static func r3Reciprocal(_ input: [Int32], into output: inout [Int32]) -> Bool {
        var f = [Int32](repeating: 0, count: p + 1)
        var g = [Int32](repeating: 0, count: p + 1)
        var v = [Int32](repeating: 0, count: p + 1)
        var r = [Int32](repeating: 0, count: p + 1)
        r[0] = 1
        f[0] = 1
        f[p - 1] = -1
        f[p] = -1
        for i in 0..<p { g[p - 1 - i] = input[i] }
        var delta = 1
        for _ in 0..<(2 * p - 1) {
            for i in stride(from: p, to: 0, by: -1) { v[i] = v[i - 1] }
            v[0] = 0
            let sign = -g[0] * f[0]
            let swap: Int32 = (delta > 0 && g[0] != 0) ? -1 : 0
            delta ^= Int(swap) & (delta ^ -delta)
            delta += 1
            for i in 0...p {
                var t = swap & (f[i] ^ g[i]); f[i] ^= t; g[i] ^= t
                t = swap & (v[i] ^ r[i]); v[i] ^= t; r[i] ^= t
            }
            for i in 0...p { g[i] = freeze3(g[i] + sign * f[i]) }
            for i in 0...p { r[i] = freeze3(r[i] + sign * v[i]) }
            for i in 0..<p { g[i] = g[i + 1] }
            g[p] = 0
        }
        let sign = f[0]
        output = (0..<p).map { sign * v[p - 1 - $0] }
        return delta == 0
    }

    /// 1/(3f) in R/q for a short invertible f
    static func rqReciprocal3(_ input: [Int32]) -> [Int32] {
        var f = [Int32](repeating: 0, count: p + 1)
        var g = [Int32](repeating: 0, count: p + 1)
        var v = [Int32](repeating: 0, count: p + 1)
        var r = [Int32](repeating: 0, count: p + 1)
        r[0] = reciprocalQ(3)
        f[0] = 1
        f[p - 1] = -1
        f[p] = -1
        for i in 0..<p { g[p - 1 - i] = input[i] }
        var delta = 1
        for _ in 0..<(2 * p - 1) {
            for i in stride(from: p, to: 0, by: -1) { v[i] = v[i - 1] }
            v[0] = 0
            let swap: Int32 = (delta > 0 && g[0] != 0) ? -1 : 0
            delta ^= Int(swap) & (delta ^ -delta)
            delta += 1
            for i in 0...p {
                var t = swap & (f[i] ^ g[i]); f[i] ^= t; g[i] ^= t
                t = swap & (v[i] ^ r[i]); v[i] ^= t; r[i] ^= t
            }
            let f0 = f[0]
            let g0 = g[0]
            for i in 0...p { g[i] = freezeQ(f0 * g[i] - g0 * f[i]) }
            for i in 0...p { r[i] = freezeQ(f0 * r[i] - g0 * v[i]) }
            for i in 0..<p { g[i] = g[i + 1] }
            g[p] = 0
        }
        let scale = reciprocalQ(f[0])
        return (0..<p).map { freezeQ(scale * v[p - 1 - $0]) }
    }

    // MARK: Randomness

    /// Coefficients in -1...1, uniformly
    private static func smallRandom() -> [Int32] {
        (0..<p).map { _ in
            let x = UInt64(UInt32.random(in: 0...UInt32.max) & 0x3fff_ffff)
            return Int32((x * 3) >> 30) - 1
        }
    }

    /// Exactly w nonzero coefficients, positions uniform
    static func shortRandom() -> [Int32] {
        var keys = [UInt32](repeating: UInt32.max, count: 1024)
        for i in 0..<p {
            let x = UInt32.random(in: 0...UInt32.max)
            keys[i] = i < w ? (x & 0xffff_fffe) : ((x & 0xffff_fffd) | 1)
        }
        sortNetwork(&keys)
        return (0..<p).map { Int32(keys[$0] & 3) - 1 }
    }

    /// Bitonic sort, the same comparisons whatever the values
    private static func sortNetwork(_ x: inout [UInt32]) {
        let n = x.count
        var k = 2
        while k <= n {
            var j = k / 2
            while j > 0 {
                for i in 0..<n {
                    let l = i ^ j
                    guard l > i else { continue }
                    let a = x[i]
                    let b = x[l]
                    let low = min(a, b)
                    let high = max(a, b)
                    if i & k == 0 { x[i] = low; x[l] = high } else { x[i] = high; x[l] = low }
                }
                j /= 2
            }
            k *= 2
        }
    }

    // MARK: Encodings

    static func smallEncode(_ f: [Int32]) -> [UInt8] {
        var out = [UInt8]()
        out.reserveCapacity(smallBytes)
        for i in 0..<(p / 4) {
            var x = UInt32(f[4 * i] + 1)
            x += UInt32(f[4 * i + 1] + 1) << 2
            x += UInt32(f[4 * i + 2] + 1) << 4
            x += UInt32(f[4 * i + 3] + 1) << 6
            out.append(UInt8(x))
        }
        out.append(UInt8(f[p - 1] + 1))
        return out
    }

    private static func rqEncode(_ r: [Int32]) -> [UInt8] {
        var out = [UInt8]()
        out.reserveCapacity(publicKeyBytes)
        mixedRadixEncode(values: r.map { UInt16($0 + q12) }, moduli: [UInt16](repeating: UInt16(q), count: p), into: &out)
        return out
    }

    private static func roundedEncode(_ r: [Int32]) -> [UInt8] {
        var out = [UInt8]()
        out.reserveCapacity(roundedBytes)
        mixedRadixEncode(values: r.map { UInt16(($0 + q12) / 3) }, moduli: [UInt16](repeating: UInt16((q + 2) / 3), count: p),
                         into: &out)
        return out
    }

    static func rqDecode(_ bytes: [UInt8]) -> [Int32]? {
        let values = mixedRadixDecode(bytes, moduli: [UInt16](repeating: UInt16(q), count: p))
        guard values.allSatisfy({ Int32($0) < q }) else { return nil }
        return values.map { Int32($0) - q12 }
    }

    private static func roundedDecode(_ bytes: [UInt8]) -> [Int32] {
        mixedRadixDecode(bytes, moduli: [UInt16](repeating: UInt16((q + 2) / 3), count: p)).map { Int32($0) * 3 - q12 }
    }

    private static func mixedRadixEncode(values: [UInt16], moduli: [UInt16], into out: inout [UInt8]) {
        if values.count == 1 {
            var r = values[0]
            var m = moduli[0]
            while m > 1 {
                out.append(UInt8(truncatingIfNeeded: r))
                r >>= 8
                m = UInt16((UInt32(m) + 255) >> 8)
            }
            return
        }
        var nextValues = [UInt16]()
        var nextModuli = [UInt16]()
        var i = 0
        while i < values.count - 1 {
            let m0 = UInt32(moduli[i])
            var r = UInt32(values[i]) + UInt32(values[i + 1]) * m0
            var m = UInt32(moduli[i + 1]) * m0
            while m >= 16384 {
                out.append(UInt8(truncatingIfNeeded: r))
                r >>= 8
                m = (m + 255) >> 8
            }
            nextValues.append(UInt16(r))
            nextModuli.append(UInt16(m))
            i += 2
        }
        if i < values.count {
            nextValues.append(values[i])
            nextModuli.append(moduli[i])
        }
        mixedRadixEncode(values: nextValues, moduli: nextModuli, into: &out)
    }

    private static func mixedRadixDecode(_ bytes: [UInt8], moduli: [UInt16]) -> [UInt16] {
        var cursor = 0
        func take() -> UInt32 {
            defer { cursor += 1 }
            return cursor < bytes.count ? UInt32(bytes[cursor]) : 0
        }
        func decode(_ moduli: [UInt16]) -> [UInt16] {
            let count = moduli.count
            if count == 1 {
                let m = UInt32(moduli[0])
                if m == 1 { return [0] }
                if m <= 256 { return [UInt16(take() % m)] }
                let low = take()
                return [UInt16((low + (take() << 8)) % m)]
            }
            var nextModuli = [UInt16]()
            var bottomR = [UInt32]()
            var bottomT = [UInt32]()
            var i = 0
            while i < count - 1 {
                let m = UInt32(moduli[i]) * UInt32(moduli[i + 1])
                if m > 256 * 16383 {
                    bottomT.append(256 * 256)
                    let low = take()
                    bottomR.append(low + 256 * take())
                    nextModuli.append(UInt16((((m + 255) >> 8) + 255) >> 8))
                } else if m >= 16384 {
                    bottomT.append(256)
                    bottomR.append(take())
                    nextModuli.append(UInt16((m + 255) >> 8))
                } else {
                    bottomT.append(1)
                    bottomR.append(0)
                    nextModuli.append(UInt16(m))
                }
                i += 2
            }
            if i < count { nextModuli.append(moduli[i]) }
            let upper = decode(nextModuli)
            var out = [UInt16]()
            i = 0
            while i < count - 1 {
                let r = bottomR[i / 2] + bottomT[i / 2] * UInt32(upper[i / 2])
                let m0 = UInt32(moduli[i])
                out.append(UInt16(r % m0))
                out.append(UInt16((r / m0) % UInt32(moduli[i + 1])))
                i += 2
            }
            if i < count { out.append(upper[i / 2]) }
            return out
        }
        return decode(moduli)
    }
}
