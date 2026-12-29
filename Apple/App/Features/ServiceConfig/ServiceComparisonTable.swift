import ServiceCatalog
import SwiftUI

/// A section's services side by side
struct ServiceComparisonTable: View {
    let category: ServiceCategory
    var scope: DeploymentScope = .publicInternet
    var selected: Set<ServiceID> = []

    private var entries: [ServiceComparison] {
        ServiceComparison.entries(in: category, scope: scope, selected: selected)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !category.summary.isEmpty {
                Text(LocalizedStringKey(category.summary))
            }
            if category == .vpn {
                VPNComparisonGrid()
            } else if !entries.isEmpty {
                grid
            }
        }
    }

    private var grid: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text("Service")
                Text("Memory")
                Text("Disk")
                Text("Apps")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            ForEach(entries, id: \.id) { entry in
                Divider()
                row(entry)
            }
        }
    }

    @ViewBuilder
    private func row(_ entry: ServiceComparison) -> some View {
        let service = ServiceRegistry.service(entry.id)
        GridRow {
            Text(verbatim: service?.displayName ?? entry.id.rawValue).font(.subheadline.weight(.semibold))
            Text(verbatim: service.map { ServiceMemory.text($0.resources.memoryMB) } ?? "—")
                .monospacedDigit()
            Text(verbatim: service.map { "\($0.resources.diskGB) GB" } ?? "—")
                .monospacedDigit()
            Text(verbatim: UIL10n.string(entry.apps))
        }
        .font(.subheadline)
        GridRow {
            Text(verbatim: UIL10n.string(entry.bestFor))
                .font(.caption)
                .foregroundStyle(.secondary)
                .gridCellColumns(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The VPN protocols by speed, stealth and simplicity
private struct VPNComparisonGrid: View {
    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
                Text("Protocol")
                Text("Speed")
                Text("Stealth")
                Text("Ease of use")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            ForEach(VPNProtocolInfo.all) { info in
                Divider()
                GridRow {
                    Text(verbatim: ServiceRegistry.service(info.serviceID)?.displayName ?? info.serviceID.rawValue)
                        .font(.subheadline.weight(.semibold))
                    RatingDots(value: info.speed)
                    RatingDots(value: info.stealth)
                    RatingDots(value: info.simplicity)
                }
            }
        }
    }
}

/// Memory as people read it
enum ServiceMemory {
    static func text(_ megabytes: Int) -> String {
        megabytes >= 1024
            ? "\(Int((Double(megabytes) / 1024).rounded(.up))) GB"
            : "\(megabytes) MB"
    }
}
