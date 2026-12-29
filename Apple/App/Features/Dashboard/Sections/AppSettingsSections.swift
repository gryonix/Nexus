import ServerControl
import ServiceCatalog
import SwiftUI

/// Draws a service's app settings from the catalog, grouped
struct AppSettingsSections: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let onUpdate: (Deployment) -> Void

    private var settings: [AppSetting] { AppSettingRegistry.settings(for: service.id) }

    var body: some View {
        ForEach([AppSetting.Group.access, .parameters, .mail, .configFile], id: \.rawValue) { group in
            let rows = settings.filter { $0.group == group }
            let live = rows.filter { !$0.needsRestart }
            let restarting = rows.filter(\.needsRestart)
            if !live.isEmpty { section(live, header: group, restarts: false, file: false) }
            if !restarting.isEmpty {
                section(restarting, header: live.isEmpty ? group : nil, restarts: true, file: group == .configFile)
            }
        }
        if DashboardViewModel.dohServices[service.id] != nil {
            Section { DohAddressRow(viewModel: viewModel, service: service.id) }
        }
    }

    private func section(_ rows: [AppSetting], header group: AppSetting.Group?, restarts: Bool, file: Bool) -> some View {
        Section {
            ForEach(rows) { setting in
                AppSettingRow(viewModel: viewModel, setting: setting, onUpdate: onUpdate)
            }
        } header: {
            if let group { Text(Self.header(for: group)) }
        } footer: {
            if file {
                Text("These edit the service's configuration file on the server and restart it. Changes you made to that file by hand may be overwritten.")
            } else if restarts { Text("Changing these restarts the service.") }
        }
    }
}

extension AppSettingsSections {
    static func header(for group: AppSetting.Group) -> LocalizedStringKey {
        switch group {
        case .access: return "Registration and access"
        case .parameters: return "App settings"
        case .mail: return "Outgoing mail"
        case .configFile: return "Configuration file"
        }
    }
}

private struct AppSettingRow: View {
    var viewModel: DashboardViewModel
    let setting: AppSetting
    let onUpdate: (Deployment) -> Void
    @State private var pending: String?

    private var current: String { viewModel.deployment.serviceSettings.value(of: setting) }

    var body: some View {
        control
            .confirmationDialog(
                LocalizedStringKey(setting.confirmation?.title ?? ""),
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible
            ) {
                if let value = pending, let confirmation = setting.confirmation {
                    Button(LocalizedStringKey(confirmation.button), role: .destructive) { apply(value) }
                        .dangerTint()
                }
            } message: {
                Text(LocalizedStringKey(setting.confirmation?.message ?? ""))
            }
    }

    @ViewBuilder
    private var control: some View {
        switch setting.kind {
        case .toggle: toggleRow
        case .choice(let choices): choiceRow(choices)
        case .number(let unit, let range): NumberSettingRow(setting: setting, unit: unit, range: range,
                                                            current: current, onApply: request)
        case .text(let placeholder, let validation):
            TextSettingRow(setting: setting, placeholder: placeholder, validation: validation,
                           current: current, onApply: request)
        case .secret:
            SecretSettingRow(setting: setting, isSet: viewModel.deployment.serviceSettings.isSecretSet(setting),
                             onApply: apply)
        }
    }

    private var title: some View {
        Text(LocalizedStringKey(setting.title))
            .infoNote(LocalizedStringKey(setting.title), LocalizedStringKey(setting.note))
    }

    private var toggleRow: some View {
        Toggle(isOn: Binding(get: { current == "true" },
                             set: { request($0 ? "true" : "false") })) { title }
    }

    private func choiceRow(_ choices: [AppSetting.Choice]) -> some View {
        Picker(selection: Binding(get: { current }, set: request)) {
            ForEach(choices, id: \.value) { Text(LocalizedStringKey($0.title)).tag($0.value) }
        } label: { title }
    }

    private func request(_ value: String) {
        guard value != current else { return }
        if setting.needsConfirmation(for: value) != nil { pending = value } else { apply(value) }
    }

    private func apply(_ value: String) {
        pending = nil
        Task {
            if let updated = await viewModel.setAppSetting(setting, to: value) { onUpdate(updated) }
        }
    }
}

private struct NumberSettingRow: View {
    let setting: AppSetting
    let unit: String
    let range: ClosedRange<Int>
    let current: String
    let onApply: (String) -> Void
    @State private var draft = ""

    var body: some View {
        HStack {
            Text(LocalizedStringKey(setting.title))
                .infoNote(LocalizedStringKey(setting.title), LocalizedStringKey(setting.note))
            Spacer(minLength: 8)
            TextField("", text: $draft)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 80)
            Text(unit).foregroundStyle(.secondary)
            if isApplicable {
                Button("Apply") { onApply(draft) }
            }
        }
        .onAppear { draft = current }
    }

    private var isApplicable: Bool {
        guard let number = Int(draft) else { return false }
        return range.contains(number) && draft != current
    }
}

private struct TextSettingRow: View {
    let setting: AppSetting
    let placeholder: String
    let validation: AppSetting.Validation
    let current: String
    let onApply: (String) -> Void
    @State private var draft = ""

    var body: some View {
        HStack {
            Text(LocalizedStringKey(setting.title))
                .infoNote(LocalizedStringKey(setting.title), LocalizedStringKey(setting.note))
            Spacer(minLength: 8)
            TextField(placeholder, text: $draft)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 280)
                #if os(iOS) || os(tvOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #endif
                .onSubmit { if isApplicable { onApply(draft) } }
            if isApplicable {
                Button("Apply") { onApply(draft) }
            }
        }
        .onAppear { draft = current }
    }

    private var isApplicable: Bool {
        draft != current && validation.accepts(draft)
    }
}

private struct SecretSettingRow: View {
    let setting: AppSetting
    let isSet: Bool
    let onApply: (String) -> Void
    @State private var draft = ""

    var body: some View {
        HStack {
            Text(LocalizedStringKey(setting.title))
                .infoNote(LocalizedStringKey(setting.title), LocalizedStringKey(setting.note))
            Spacer(minLength: 8)
            SecureField(isSet ? "\u{2022}\u{2022}\u{2022}\u{2022}\u{2022} set" : "", text: $draft)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 280)
            if !draft.isEmpty && !draft.contains("'") {
                Button("Save") { onApply(draft); draft = "" }
            } else if isSet {
                Button("Remove", role: .destructive) { onApply("") }.dangerTint()
            }
        }
    }
}
