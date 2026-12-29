import SwiftUI

extension ServiceUser {
    var shownName: String { displayName.isEmpty ? login : displayName }
}

/// The words for a role
func serviceUserRoleTitle(_ role: String) -> Text {
    switch role {
    case "admin": return Text("Admin")
    case "user": return Text("User")
    case "pending": return Text("Waiting for approval")
    case "player": return Text("Player")
    case "operator": return Text("Operator")
    case "default": return Text("Default user")
    case "manager": return Text("Manager")
    case "viewer": return Text("Viewer")
    default: return Text(verbatim: role)
    }
}

/// A stored size in the units people read
func serviceUserSizeText(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .binary)
}

struct ServiceUserRow: View {
    let user: ServiceUser

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(verbatim: user.shownName).font(.callout).lineLimit(1)
                if user.role == "admin" { badge("Admin") }
                if user.isSelf { badge("App sign-in") }
                if !user.enabled { badge("Off") }
            }
            if user.shownName != user.login || (!user.email.isEmpty && user.email != user.login) {
                Text(verbatim: details)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            if user.quotaBytes > 0 { quotaBar }
        }
        .opacity(user.enabled ? 1 : 0.55)
    }

    private var details: String {
        var parts: [String] = []
        for part in [user.login, user.email] where !part.isEmpty && !parts.contains(part) { parts.append(part) }
        return parts.joined(separator: " · ")
    }

    private var quotaBar: some View {
        VStack(alignment: .leading, spacing: 2) {
            ProgressView(value: Double(min(user.usedBytes, user.quotaBytes)),
                         total: Double(user.quotaBytes))
            Text(verbatim: "\(serviceUserSizeText(user.usedBytes)) / \(serviceUserSizeText(user.quotaBytes))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
    }

    private func badge(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(.secondary.opacity(0.18), in: Capsule())
    }
}
