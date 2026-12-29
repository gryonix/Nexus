import ServiceCatalog
import SwiftUI

struct ServicePickerSheet: View {
    let category: ServiceCategory
    /// Which members this deployment can actually run
    let scope: DeploymentScope
    /// What is ticked already, so an add-on sees its hub
    let selected: Set<ServiceID>
    let binding: (ServiceID) -> Binding<Bool>
    let note: (ServiceID) -> LocalizedStringKey?

    @PaneDismiss private var dismiss

    private var services: [any ManagedService] {
        ServiceRegistry.services(in: category, scope: scope, selected: selected)
    }

    /// Several at once, or exactly one?
    private var allowsSeveral: Bool { category.selection != .exclusive }

    var body: some View {
        PaneStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(services, id: \.id) { service in
                        row(service)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(sheetBackground)
            .screenTitle(LocalizedStringKey(category.title))
            #if os(iOS) || os(tvOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    InfoNote(title: LocalizedStringKey(category.title)) { comparison }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 460)
        #endif
    }

    /// The section's rule, then its services compared
    private var comparison: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(allowsSeveral
                 ? "Pick as many as you need — they run side by side."
                 : "Only one of these can run on a server: they want the same ports.")
                .font(.callout.weight(.semibold))
            ServiceComparisonTable(category: category, scope: scope, selected: selected)
        }
    }

    /// One product
    private func row(_ service: any ManagedService) -> some View {
        let isOn = binding(service.id)
        let toggle = {
            if allowsSeveral || !isOn.wrappedValue { isOn.wrappedValue.toggle() }
        }
        return HStack(alignment: .center, spacing: 12) {
            Button(action: toggle) { productLabel(service) }
                .buttonStyle(.plain)
            if let note = note(service.id) {
                InfoNote(LocalizedStringKey(service.displayName), note)
            }
            Button(action: toggle) { checkmark(isOn.wrappedValue) }
                .buttonStyle(.plain)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCardBackground(fallback: GlassPalette.cardBase)
        .accessibilityAddTraits(isOn.wrappedValue ? .isSelected : [])
    }

    private func productLabel(_ service: any ManagedService) -> some View {
        HStack(spacing: 12) {
            Image(systemName: service.systemImage)
                .font(.title3)
                .foregroundStyle(.tint)
                .rowIconFrame(28)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: service.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Needs about \(ServiceMemory.text(service.resources.memoryMB))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
        }
        .contentShape(Rectangle())
    }

    private func checkmark(_ isOn: Bool) -> some View {
        Image(systemName: isOn
              ? (allowsSeveral ? "checkmark.circle.fill" : "largecircle.fill.circle")
              : "circle")
            .font(.title3)
            .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
    }

    private var sheetBackground: Color {
        #if os(iOS) || os(tvOS)
        Color(.systemGroupedBackground)
        #else
        Color.clear
        #endif
    }
}

struct ServiceCategoryLabel: View {
    let category: ServiceCategory

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            CategoryIcon(category: category)
                .foregroundStyle(.tint)
                .frame(width: 22, alignment: .leading)
            Text(LocalizedStringKey(category.title))
        }
    }
}
