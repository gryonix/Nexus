/// One setting of a service's own application, described as data.
/// The dashboard draws it and applies it by re-applying the service.
public struct AppSetting: Sendable, Hashable, Identifiable {
    public enum Group: String, Sendable {
        case access
        case parameters
        case mail
        case configFile
    }

    public struct Choice: Sendable, Hashable {
        public let value: String
        public let title: String
    }

    public enum Kind: Sendable, Hashable {
        case toggle
        case choice([Choice])
        case number(unit: String, range: ClosedRange<Int>)
        case text(placeholder: String, validation: Validation)
        case secret
    }

    /// Which characters a free text value may hold
    public enum Validation: Sendable, Hashable {
        case host
        case line
        case email
        case hostList
        case name
        case region

        public func accepts(_ value: String) -> Bool {
            switch self {
            case .region:
                return value.isEmpty || (value.count == 2 && value.allSatisfy { $0.isASCII && $0.isUppercase })
            case .host:
                return value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || ".-:_".contains($0)) }
            case .hostList:
                return value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || ".-,_".contains($0)) }
            case .name:
                return value.count <= 59 && value.allSatisfy {
                    $0.isASCII && ($0.isLetter || $0.isNumber || " .,!?-_:()[]+&/".contains($0)) }
            case .line, .email:
                return !value.contains { $0.isNewline || $0.asciiValue.map { $0 < 32 } == true
                    || "\"'\\$`#".contains($0) }
            }
        }
    }

    /// Sent instead of a secret to remove it
    public static let secretClear = "\u{0}clear"
    /// Stored in the profile instead of a secret
    public static let secretMarker = "set"

    /// Asks before a value that weakens access is applied
    public struct Confirmation: Sendable, Hashable {
        public let triggerValue: String
        public let title: String
        public let message: String
        public let button: String
    }

    public let key: String
    public let service: ServiceID
    public let group: Group
    public let kind: Kind
    public let defaultValue: String
    public let title: String
    public let note: String
    public let needsRestart: Bool
    public let confirmation: Confirmation?

    public var id: String { key }

    public init(key: String, service: ServiceID, group: Group, kind: Kind,
                defaultValue: String, title: String, note: String,
                needsRestart: Bool = false, confirmation: Confirmation? = nil) {
        self.key = key
        self.service = service
        self.group = group
        self.kind = kind
        self.defaultValue = defaultValue
        self.title = title
        self.note = note
        self.needsRestart = needsRestart
        self.confirmation = confirmation
    }

    public func needsConfirmation(for value: String) -> Confirmation? {
        confirmation.flatMap { $0.triggerValue == value ? $0 : nil }
    }

    /// Values the setting accepts; empty for a free number
    public var allowedValues: [String] {
        switch kind {
        case .toggle: return ["true", "false"]
        case .choice(let choices): return choices.map(\.value)
        case .number, .text, .secret: return []
        }
    }
}

extension AppSetting.Choice {
    public static func list(_ values: [String]) -> [AppSetting.Choice] {
        values.map { AppSetting.Choice(value: $0, title: $0) }
    }
}

extension AppSetting {
    public var isSecret: Bool { kind == .secret }
}
