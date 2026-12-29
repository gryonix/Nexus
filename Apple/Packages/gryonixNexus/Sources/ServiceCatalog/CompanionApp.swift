import Foundation

/// A service's own phone app, and where to get it.
public struct CompanionApp: Sendable, Equatable {
    public let name: String
    public let appStoreID: String?
    public let iosURLScheme: String?
    public let androidPackage: String?

    public init(name: String, appStoreID: String? = nil,
                iosURLScheme: String? = nil, androidPackage: String? = nil) {
        self.name = name
        self.appStoreID = appStoreID
        self.iosURLScheme = iosURLScheme
        self.androidPackage = androidPackage
    }

    public static let tailscale = CompanionApp(
        name: "Tailscale", appStoreID: "1470499037",
        iosURLScheme: nil, androidPackage: "com.tailscale.ipn")

    public static let gryonixVPN = CompanionApp(
        name: "gryonixVPN", appStoreID: nil,
        iosURLScheme: "gryonixvpn", androidPackage: "com.skaymer.gryonixvpn")

    public var storeURL: URL? {
        appStoreID.flatMap { URL(string: "itms-apps://apps.apple.com/app/id\($0)") }
    }

    public var macStoreURL: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)") }
    }

    public var schemeProbeURL: URL? {
        iosURLScheme.flatMap { URL(string: "\($0)://") }
    }
}

/// What the "open app" button does for one service.
public enum CompanionTarget: Equatable, Sendable {
    case app(URL)
    case store(URL)
    case web(URL)

    public var isWeb: Bool {
        if case .web = self { return true }
        return false
    }

    public var isStore: Bool {
        if case .store = self { return true }
        return false
    }
}

public enum CompanionLauncher {
    /// App if installed, else its store page, else the website.
    public static func iosTarget(app: CompanionApp?, canOpen: (URL) -> Bool,
                                 web: URL?) -> CompanionTarget? {
        if let probe = app?.schemeProbeURL, canOpen(probe) { return .app(probe) }
        if let store = app?.storeURL { return .store(store) }
        return web.map(CompanionTarget.web)
    }

    public static func macTarget(app: CompanionApp?, web: URL?) -> CompanionTarget? {
        if let store = app?.macStoreURL { return .store(store) }
        return web.map(CompanionTarget.web)
    }
}

extension ManagedService {
    public var companionApps: [CompanionApp] { [] }
}
