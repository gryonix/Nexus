import ServerControl
import ServiceCatalog
import SwiftUI

/// The services behind the down tile; a tap opens one
struct DownServiceRows: View {
    struct Entry: Identifiable {
        let server: Deployment
        let service: ServiceID?

        var id: String { "\(server.id)/\(service?.rawValue ?? "")" }
    }

    let entries: [Entry]
    let open: (Entry) -> Void

    var body: some View {
        VStack(spacing: 6) {
            ForEach(entries) { entry in
                Button { open(entry) } label: {
                    HStack {
                        Image(systemName: "exclamationmark.octagon.fill").foregroundStyle(.red)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: title(entry)).font(.body.weight(.medium))
                            if entry.service != nil {
                                Text(verbatim: entry.server.name).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassPanel(in: RoundedRectangle(cornerRadius: 12), fallback: Color.secondary.opacity(0.12), tint: nil)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func title(_ entry: Entry) -> String {
        guard let id = entry.service else { return entry.server.name }
        return ServiceRegistry.service(id).map { ServiceOwnNames.shared.title($0, server: entry.server.id) } ?? id.rawValue
    }
}
