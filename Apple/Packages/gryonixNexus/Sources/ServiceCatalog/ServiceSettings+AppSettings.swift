extension ServiceSettings {
    /// The stored value of an app setting, or its default
    public func value(of setting: AppSetting) -> String {
        switch setting.key {
        case "vaultwarden_allow_signups": return Self.text(vaultwardenAllowSignups)
        case "open_webui_allow_signups": return Self.text(openWebUIAllowSignups)
        default: return appSettings[setting.key] ?? setting.defaultValue
        }
    }

    public func isSecretSet(_ setting: AppSetting) -> Bool {
        appSettings[setting.key] == AppSetting.secretMarker
    }

    public func isOn(_ setting: AppSetting) -> Bool {
        value(of: setting) == "true"
    }

    public mutating func set(_ setting: AppSetting, to value: String) {
        switch setting.key {
        case "vaultwarden_allow_signups": vaultwardenAllowSignups = value == "true"
        case "open_webui_allow_signups": openWebUIAllowSignups = value == "true"
        case _ where setting.isSecret: appSettings[setting.key] = value.isEmpty ? nil : AppSetting.secretMarker
        default: appSettings[setting.key] = value
        }
    }

    /// Entries sent to the agent beyond the typed fields
    public var appSettingEntries: [String: String] {
        appSettings.filter { AppSettingRegistry.setting(key: $0.key).map { !$0.isSecret } == true }
    }

    private static func text(_ flag: Bool) -> String { flag ? "true" : "false" }

    mutating func copyAppSettings(of id: ServiceID, from edited: ServiceSettings) {
        for setting in AppSettingRegistry.settings(for: id) {
            set(setting, to: edited.value(of: setting))
        }
    }
}

extension ServiceSettings {
    public func value(forKey key: String) -> String {
        AppSettingRegistry.setting(key: key).map { value(of: $0) } ?? ""
    }

    public func isOn(key: String) -> Bool {
        value(forKey: key) == "true"
    }

    /// Stored and different from the default
    public func isChanged(key: String) -> Bool {
        guard let setting = AppSettingRegistry.setting(key: key),
              let stored = appSettings[key] else { return false }
        return stored != setting.defaultValue
    }

    /// Stored at all, even when equal to the default
    public func isStored(key: String) -> Bool {
        appSettings[key] != nil
    }
}
