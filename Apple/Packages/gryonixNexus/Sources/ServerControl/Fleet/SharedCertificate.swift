import CryptoKit
import Foundation

/// X.509 for the home-sites authority: root and per-server intermediates
public enum SharedCertificate {
    /// What one certificate says about itself
    public struct Fields: Equatable {
        public var serial: [UInt8]
        public var issuer: String
        public var subject: String
        public var notBefore: Date
        public var notAfter: Date
        /// Uncompressed P-256 point, 65 bytes
        public var publicKey: Data
        public var issuerPublicKey: Data
        /// Empty for the root; DNS suffixes the intermediate may sign
        public var permittedNames: [String]

        public init(serial: [UInt8], issuer: String, subject: String, notBefore: Date, notAfter: Date,
                    publicKey: Data, issuerPublicKey: Data, permittedNames: [String]) {
            self.serial = serial
            self.issuer = issuer
            self.subject = subject
            self.notBefore = notBefore
            self.notAfter = notAfter
            self.publicKey = publicKey
            self.issuerPublicKey = issuerPublicKey
            self.permittedNames = permittedNames
        }

        var isRoot: Bool { publicKey == issuerPublicKey }
    }

    public static let rootName = "Nexus Home Sites"
    public static let rootLifetime: TimeInterval = 20 * 365 * 86400
    public static let intermediateLifetime: TimeInterval = 5 * 365 * 86400
    /// Renewed once less than this is left
    public static let renewalMargin: TimeInterval = 365 * 86400

    /// The part the issuer signs
    public static func tbs(_ fields: Fields) -> Data {
        let validity = DER.sequence([DER.time(fields.notBefore), DER.time(fields.notAfter)])
        return Data(DER.sequence([
            DER.tagged(0xA0, DER.integer([2])),
            DER.integer(fields.serial),
            signatureAlgorithm,
            name(fields.issuer),
            validity,
            name(fields.subject),
            subjectPublicKeyInfo(fields.publicKey),
            DER.tagged(0xA3, DER.sequence(extensions(fields))),
        ]))
    }

    /// The finished certificate from its signed part
    public static func certificate(tbs: Data, signature: Data) -> Data {
        Data(DER.sequence([[UInt8](tbs), signatureAlgorithm, DER.bitString([UInt8](signature))]))
    }

    public static func pem(_ der: Data, label: String = "CERTIFICATE") -> String {
        let body = der.base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return "-----BEGIN \(label)-----\n\(body)\n-----END \(label)-----\n"
    }

    public static func keyIdentifier(_ publicKey: Data) -> Data {
        Data(Insecure.SHA1.hash(data: publicKey))
    }

    /// Suffixes an intermediate for these domains may sign
    public static func permittedNames(domains: [String]) -> [String] {
        var names = ["local"]
        for domain in domains.map({ $0.trimmingCharacters(in: .whitespaces).lowercased() })
        where !domain.isEmpty && !names.contains(domain) && domain.parseableAsHostname {
            names.append(domain)
        }
        return names
    }

    private static let signatureAlgorithm = DER.sequence([DER.oid("1.2.840.10045.4.3.2")])

    private static func name(_ commonName: String) -> [UInt8] {
        let attribute = DER.sequence([DER.oid("2.5.4.3"), DER.tlv(0x0C, Array(commonName.utf8))])
        return DER.sequence([DER.tlv(0x31, attribute)])
    }

    private static func subjectPublicKeyInfo(_ publicKey: Data) -> [UInt8] {
        let algorithm = DER.sequence([DER.oid("1.2.840.10045.2.1"), DER.oid("1.2.840.10045.3.1.7")])
        return DER.sequence([algorithm, DER.bitString([UInt8](publicKey))])
    }

    private static func extensions(_ fields: Fields) -> [[UInt8]] {
        let basic = fields.isRoot
            ? DER.sequence([DER.boolean(true)])
            : DER.sequence([DER.boolean(true), DER.integer([0])])
        var list = [
            DER.extension("2.5.29.19", critical: true, value: basic),
            DER.extension("2.5.29.15", critical: true, value: [0x03, 0x02, 0x01, 0x06]),
            DER.extension("2.5.29.14", critical: false,
                          value: DER.tlv(0x04, [UInt8](keyIdentifier(fields.publicKey)))),
        ]
        if !fields.isRoot {
            let authority = DER.sequence([DER.tlv(0x80, [UInt8](keyIdentifier(fields.issuerPublicKey)))])
            list.append(DER.extension("2.5.29.35", critical: false, value: authority))
            let subtrees = fields.permittedNames.map { DER.sequence([DER.tlv(0x82, Array($0.utf8))]) }
            let constraints = DER.sequence([DER.tagged(0xA0, subtrees.flatMap { $0 })])
            list.append(DER.extension("2.5.29.30", critical: true, value: constraints))
        }
        return list
    }
}

extension SharedCertificate {
    /// Expiry and permitted names, read back from a certificate
    public struct Summary: Equatable {
        public let notAfter: Date
        public let permittedNames: [String]
        public let publicKey: Data
    }

    public static func summary(pem: String) -> Summary? {
        guard let der = InternalCertificateProfile.der(fromPEM: pem),
              let certificate = DER.Node.parse([UInt8](der)),
              let tbs = certificate.children.first, tbs.children.count >= 7 else { return nil }
        let offset = tbs.children[0].tag == 0xA0 ? 1 : 0
        guard let validity = tbs.children[safe: offset + 3], validity.children.count == 2,
              let notAfter = DER.date(validity.children[1]),
              let key = tbs.children[safe: offset + 5]?.children[safe: 1], key.content.count > 1 else { return nil }
        let names = tbs.children.last.map(permittedNames(in:)) ?? []
        return Summary(notAfter: notAfter, permittedNames: names, publicKey: Data(key.content.dropFirst()))
    }

    private static func permittedNames(in extensions: DER.Node) -> [String] {
        let all = extensions.children.first?.children ?? []
        guard let constraints = all.first(where: { $0.children.first?.content == DER.oidContent("2.5.29.30") }),
              let value = constraints.children.last,
              let inner = DER.Node.parse(value.content),
              let permitted = inner.children.first(where: { $0.tag == 0xA0 }) else { return [] }
        let subtrees = DER.Node.parseAll(permitted.content)
        return subtrees.compactMap { $0.children.first(where: { $0.tag == 0x82 }) }
            .compactMap { String(bytes: $0.content, encoding: .ascii) }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

private extension String {
    var parseableAsHostname: Bool {
        !hasPrefix(".") && !hasSuffix(".") && allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == ".") }
    }
}

/// The DER encoder and reader the certificates need
enum DER {
    static func tlv(_ tag: UInt8, _ content: [UInt8]) -> [UInt8] {
        [tag] + length(content.count) + content
    }

    static func length(_ count: Int) -> [UInt8] {
        if count < 0x80 { return [UInt8(count)] }
        var bytes: [UInt8] = []
        var rest = count
        while rest > 0 {
            bytes.insert(UInt8(rest & 0xFF), at: 0)
            rest >>= 8
        }
        return [0x80 | UInt8(bytes.count)] + bytes
    }

    static func sequence(_ parts: [[UInt8]]) -> [UInt8] { tlv(0x30, parts.flatMap { $0 }) }
    static func tagged(_ tag: UInt8, _ content: [UInt8]) -> [UInt8] { tlv(tag, content) }
    static func boolean(_ value: Bool) -> [UInt8] { tlv(0x01, [value ? 0xFF : 0x00]) }
    static func bitString(_ bytes: [UInt8]) -> [UInt8] { tlv(0x03, [0x00] + bytes) }

    static func integer(_ bytes: [UInt8]) -> [UInt8] {
        var trimmed = Array(bytes.drop { $0 == 0 })
        if trimmed.isEmpty { trimmed = [0] }
        if trimmed[0] & 0x80 != 0 { trimmed.insert(0, at: 0) }
        return tlv(0x02, trimmed)
    }

    static func oidContent(_ dotted: String) -> [UInt8] {
        let parts = dotted.split(separator: ".").compactMap { UInt64($0) }
        var out: [UInt8] = [UInt8(parts[0] * 40 + parts[1])]
        for var value in parts.dropFirst(2) {
            var chunk: [UInt8] = [UInt8(value & 0x7F)]
            value >>= 7
            while value > 0 {
                chunk.insert(UInt8(value & 0x7F) | 0x80, at: 0)
                value >>= 7
            }
            out += chunk
        }
        return out
    }

    static func oid(_ dotted: String) -> [UInt8] { tlv(0x06, oidContent(dotted)) }

    static func `extension`(_ id: String, critical: Bool, value: [UInt8]) -> [UInt8] {
        sequence([oid(id)] + (critical ? [boolean(true)] : []) + [tlv(0x04, value)])
    }

    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }

    /// UTCTime inside its range, GeneralizedTime outside
    static func time(_ date: Date) -> [UInt8] {
        let c = utc.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let year = c.year ?? 2000
        let rest = [c.month, c.day, c.hour, c.minute, c.second].map { String(format: "%02d", $0 ?? 0) }.joined()
        if (1950..<2050).contains(year) {
            return tlv(0x17, Array((String(format: "%02d", year % 100) + rest + "Z").utf8))
        }
        return tlv(0x18, Array((String(format: "%04d", year) + rest + "Z").utf8))
    }

    static func date(_ node: Node) -> Date? {
        guard let text = String(bytes: node.content, encoding: .ascii), text.hasSuffix("Z") else { return nil }
        let digits = text.dropLast()
        let yearLength = node.tag == 0x17 ? 2 : 4
        guard digits.count == yearLength + 10, var year = Int(digits.prefix(yearLength)) else { return nil }
        if node.tag == 0x17 { year += year < 50 ? 2000 : 1900 }
        let pairs = stride(from: yearLength, to: digits.count, by: 2).map {
            Int(digits.dropFirst($0).prefix(2)) ?? 0
        }
        let parts = DateComponents(year: year, month: pairs[0], day: pairs[1], hour: pairs[2],
                                   minute: pairs[3], second: pairs[4])
        return utc.date(from: parts)
    }

    /// One parsed element; constructed ones carry children
    struct Node {
        let tag: UInt8
        let content: [UInt8]
        let children: [Node]

        static func parse(_ bytes: [UInt8]) -> Node? {
            guard let (node, used) = read(bytes[...]), used == bytes.count else { return nil }
            return node
        }

        static func parseAll(_ bytes: [UInt8]) -> [Node] {
            var nodes: [Node] = []
            var rest = bytes[...]
            while !rest.isEmpty, let (node, used) = read(rest) {
                nodes.append(node)
                rest = rest.dropFirst(used)
            }
            return nodes
        }

        private static func read(_ bytes: ArraySlice<UInt8>) -> (Node, Int)? {
            guard bytes.count >= 2, let tag = bytes.first else { return nil }
            var index = bytes.startIndex + 1
            var count = Int(bytes[index])
            index += 1
            if count & 0x80 != 0 {
                let width = count & 0x7F
                guard width <= 4, bytes.endIndex - index >= width else { return nil }
                count = bytes[index..<index + width].reduce(0) { $0 << 8 | Int($1) }
                index += width
            }
            guard bytes.endIndex - index >= count else { return nil }
            let content = Array(bytes[index..<index + count])
            let children = tag & 0x20 != 0 ? parseAll(content) : []
            return (Node(tag: tag, content: content, children: children), index - bytes.startIndex + count)
        }
    }
}
