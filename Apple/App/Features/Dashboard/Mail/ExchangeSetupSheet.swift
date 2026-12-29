import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Steps for adding a mailbox as Exchange by hand
struct ExchangeSetupSheet: View {
    let address: String
    let host: String
    let installProfile: () -> Void
    @PaneDismiss private var dismiss

    var body: some View {
        PaneStack {
            Form {
                Section {
                    copyRow("Email", address)
                    copyRow("Server", host)
                    copyRow("Username", address)
                } header: {
                    InfoSectionHeader("Account", note: "The password is the mailbox password.")
                }
                Section("Steps") {
                    ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                        Label { Text(step) } icon: { Text(verbatim: "\(index + 1)").bold() }
                    }
                }
                Section {
                    #if os(macOS)
                    Button("Open Internet Accounts", systemImage: "at") { openAccounts() }
                    #endif
                    Button("Install as a profile instead", systemImage: "gear.badge") {
                        dismiss()
                        installProfile()
                    }
                }
            }
            .groupedForm()
            .screenTitle("Add as Exchange")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 460)
        #endif
    }

    #if os(macOS)
    private static let steps: [LocalizedStringKey] = [
        "Open System Settings → Internet Accounts → Add Account → Microsoft Exchange.",
        "Enter the email and tap Sign In, then choose Configure Manually.",
        "Enter the mailbox password. When asked, enter the server and the username above.",
    ]
    #else
    private static let steps: [LocalizedStringKey] = [
        "Open Settings → Apps → Mail → Mail Accounts → Add Account → Microsoft Exchange.",
        "Enter the email and tap Next, then choose Configure Manually.",
        "Enter the mailbox password. When asked, enter the server and the username above.",
    ]
    #endif

    private func copyRow(_ title: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(verbatim: value).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            Button("Copy", systemImage: "doc.on.doc") { Self.copy(value) }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
    }

    private static func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #elseif os(iOS)
        UIPasteboard.general.string = text
        #endif
    }

    #if os(macOS)
    private func openAccounts() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.Internet-Accounts-Settings.extension") else { return }
        NSWorkspace.shared.open(url)
    }
    #endif
}
