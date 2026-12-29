import Foundation

/// Builds a service's web-admin address from its site address.
public enum ServiceAdmin {
    public static func url(site: URL?, path: String?) -> URL? {
        guard let site, let path else { return nil }
        var base = site.absoluteString
        while base.hasSuffix("/") { base.removeLast() }
        return URL(string: base + path)
    }
}

extension ManagedService {
    public var adminPath: String? { nil }
}
