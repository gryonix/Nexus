import Foundation

/// Shared between the app and the Mac's DNS proxy
public enum DNSProxyKeys {
    public static let dohURL = "dohURL"
}

/// A device name as AdGuard Home's ClientID
public enum DoHClientID {
    private static let maxLength = 63

    public static func from(_ name: String) -> String? {
        let latin = name.applyingTransform(.toLatin, reverse: false) ?? name
        let plain = (latin.applyingTransform(.stripDiacritics, reverse: false) ?? latin).lowercased()
        var id = ""
        for scalar in plain.unicodeScalars {
            let kept = ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar)
            if kept {
                id.unicodeScalars.append(scalar)
            } else if !id.isEmpty, !id.hasSuffix("-") {
                id.append("-")
            }
        }
        while id.hasSuffix("-") { id.removeLast() }
        id = String(id.prefix(maxLength))
        while id.hasSuffix("-") { id.removeLast() }
        return id.isEmpty ? nil : id
    }

    /// The secret address with the device name appended
    public static func url(_ base: String, device: String) -> String {
        guard let id = from(device) else { return base }
        let trimmed = base.hasSuffix("/") ? String(base.dropLast()) : base
        return "\(trimmed)/\(id)"
    }
}

/// DNS over TCP: a two-byte length before each message
public enum DNSStreamFraming {
    /// Takes every complete message off the front of the buffer
    public static func split(_ buffer: inout Data) -> [Data] {
        var messages: [Data] = []
        while buffer.count >= 2 {
            let start = buffer.startIndex
            let length = Int(buffer[start]) << 8 | Int(buffer[start + 1])
            guard buffer.count >= 2 + length else { break }
            messages.append(Data(buffer[(start + 2)..<(start + 2 + length)]))
            buffer = Data(buffer.dropFirst(2 + length))
        }
        return messages
    }

    public static func frame(_ message: Data) -> Data {
        var framed = Data([UInt8(message.count >> 8 & 0xFF), UInt8(message.count & 0xFF)])
        framed.append(message)
        return framed
    }
}
