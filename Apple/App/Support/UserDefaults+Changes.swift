import Foundation

extension UserDefaults {
    /// Writes only what is different
    func setIfChanged(_ value: Any?, forKey key: String) {
        let stored = object(forKey: key) as? NSObject
        guard let value else {
            if stored != nil { removeObject(forKey: key) }
            return
        }
        if let stored, stored.isEqual(value) { return }
        set(value, forKey: key)
    }
}
