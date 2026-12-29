import ServerControl
import ServiceCatalog
import SwiftUI

struct HomeOnlyRow: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let onUpdate: (Deployment) -> Void
    @State private var applying = false
    @State private var draft = HomeOnlyDraft()

    var body: some View {
        if viewModel.offersHomeOnly(service) {
            VStack(alignment: .leading, spacing: 10) {
                accessPicker
                failureLine
                if viewModel.accessMode(service.id).isClosedToInternet {
                    if let host = webHost {
                        HomeNameLine(host: host, name: viewModel.accessReports[service.id]?.localNames[host])
                        HomeOnlyReachLine(host: host)
                    }
                    PublicPortsStatus(viewModel: viewModel, service: service)
                    driftLine
                }
            }
            .task { await viewModel.loadAccessReports() }
            .onChange(of: draft) { offerEdit() }
        }
    }

    private var webHost: String? {
        service.webIngress(viewModel.deployment.serviceContext)?.hostname
    }

    /// The modes this service can be set to
    private var modes: [AccessMode] {
        webHost == nil ? [.homeAndVPN, .internet] : AccessMode.allCases
    }

    /// Tells the bar whether the choice waits
    private func offerEdit() {
        let field = $draft
        let edit = PendingRowEdits.Edit(
            id: "home-only-\(service.id.rawValue)", text: .apply,
            apply: { await applyDraft(field.wrappedValue) },
            revert: { field.wrappedValue = HomeOnlyDraft() })
        viewModel.rowEdits.offer(edit, changed: draft.waits(saved: viewModel.accessMode(service.id)))
    }

    /// Applies the waiting choice; false when it failed
    private func applyDraft(_ asked: HomeOnlyDraft) async -> Bool {
        if let wanted = asked.mode, asked.waits(saved: viewModel.accessMode(service.id)) {
            await apply(wanted)
        }
        draft = HomeOnlyDraft()
        return viewModel.homeOnlyFailures[service.id] == nil
    }

    /// Applies the mode, showing progress meanwhile
    private func apply(_ wanted: AccessMode) async {
        applying = true
        onUpdate(await viewModel.setAccess(service, wanted))
        applying = false
    }

    @ViewBuilder
    private var failureLine: some View {
        if let failure = viewModel.homeOnlyFailures[service.id], !applying {
            HStack(alignment: .top) {
                Text(verbatim: failure)
                    .foregroundStyle(StatusColor.warning)
                Spacer()
                Button("Try again") { Task { await apply(viewModel.accessMode(service.id)) } }
                    .buttonStyle(.borderless)
            }
            .font(.caption)
        }
    }

    @ViewBuilder
    private var driftLine: some View {
        if let report = viewModel.accessReports[service.id], !report.inSync, !applying {
            HStack(alignment: .top) {
                Text("The server's settings no longer match this choice.")
                    .foregroundStyle(StatusColor.warning)
                Spacer()
                Button("Try again") { Task { await apply(viewModel.accessMode(service.id)) } }
                    .buttonStyle(.borderless)
            }
            .font(.caption)
        }
    }

    private var accessPicker: some View {
        let shown = draft.mode ?? viewModel.accessMode(service.id)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("Who can open it")
                if applying { ProgressView().controlSize(.small) }
            }
            Picker("Who can open it", selection: Binding(get: { shown }, set: { draft.mode = $0 })) {
                ForEach(modes, id: \.self) { Text(AccessModeText.title($0)) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(applying)
            Text(AccessModeText.detail(shown))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// The wording of each access mode
enum AccessModeText {
    static func title(_ mode: AccessMode) -> LocalizedStringKey {
        switch mode {
        case .homeOnly: "Only at home"
        case .homeAndVPN: "Home + VPN"
        case .internet: "Internet"
        }
    }

    static func detail(_ mode: AccessMode) -> LocalizedStringKey {
        switch mode {
        case .homeOnly: "Only devices in your home network get in; VPN clients are refused."
        case .homeAndVPN: "Closed from the internet; works in your home network and over your VPN."
        case .internet: "Open to anyone on the internet."
        }
    }
}

/// The access choice that waits to be applied
struct HomeOnlyDraft: Equatable {
    var mode: AccessMode?

    /// Whether the choice differs from the server
    func waits(saved: AccessMode) -> Bool {
        mode.map { $0 != saved } ?? false
    }
}

private struct HomeNameLine: View {
    let host: String
    let name: String?

    var body: some View {
        if let name {
            Text(UIL10n.string("Name at home: %@", name))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 16)
        }
    }
}

/// What the relay found open from outside
private struct PublicPortsStatus: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService

    var body: some View {
        if let verdict = viewModel.publicPortVerdicts[service.id] {
            HStack {
                switch verdict {
                case .closed:
                    Text("Closed from the internet ✓")
                        .foregroundStyle(StatusColor.ok)
                case .open(let ports):
                    Text(UIL10n.string("Still open from the internet on: %@",
                                       ports.map(String.init).joined(separator: ", ")))
                        .foregroundStyle(StatusColor.warning)
                }
                Spacer()
                Button("Check again") { Task { await viewModel.probePublicPorts(of: service) } }
                    .buttonStyle(.borderless)
            }
            .font(.caption)
            .padding(.leading, 16)
        }
    }
}

struct SiteDNSControls: View {
    var viewModel: DashboardViewModel
    let service: any ManagedService
    let onUpdate: (Deployment) -> Void
    @State private var busy = false
    @State private var report: [String] = []
    @State private var manual: HomeOnlyDNS.Manual?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(removed ? "Restore DNS record" : "Remove public DNS record") { run(removed ? .restore : .remove) }
                .disabled(busy)
            Text(viewModel.isHomeOnly(service.id)
                 ? "Removing the record only hides the site; the guard is what keeps it closed."
                 : "The record points this name at the server. Without it the site cannot be found from the internet.")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(report, id: \.self) { Text($0).font(.caption).foregroundStyle(.secondary) }
        }
        .padding(.leading, 16)
        .paneSheet(item: $manual) { pending in
            DNSByHandSheet(manual: pending) {
                onUpdate(viewModel.markDNSRemoved(service, pending.action == .remove))
                manual = nil
            }
        }
    }

    private var removed: Bool { viewModel.isDNSRemoved(service.id) }

    private func run(_ action: HomeOnlyDNS.Action) {
        busy = true
        report = []
        Task {
            let outcome = await HomeOnlyDNS.change(action, service, in: viewModel.deployment)
            switch outcome {
            case .done(let lines):
                report = lines
                onUpdate(viewModel.markDNSRemoved(service, action == .remove))
            case .failed(let lines):
                report = lines
            case .manual(let instructions):
                manual = instructions
            }
            busy = false
        }
    }
}

extension HomeOnlyDNS.Manual: Identifiable {
    var id: String { lines.joined(separator: "|") + (action == .remove ? "-" : "+") }
}

private struct DNSByHandSheet: View {
    let manual: HomeOnlyDNS.Manual
    let done: () -> Void

    var body: some View {
        PaneStack {
            GroupedList {
                Section {
                    Text(manual.action == .remove
                         ? "Remove these records at your DNS provider, then tap Done."
                         : "Add these records at your DNS provider, then tap Done.")
                }
                Section {
                    ForEach(manual.lines, id: \.self) { Text($0).font(.body.monospaced()).textSelection(.enabled) }
                }
            }
            .navigationTitle("Change the DNS record by hand")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: done) }
            }
        }
    }
}
