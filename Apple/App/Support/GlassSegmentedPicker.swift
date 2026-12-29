import SwiftUI

/// Segmented choice drawn as Liquid Glass on the Mac
struct GlassSegmentedPicker<Item: Hashable & Identifiable, Title: View>: View {
    let items: [Item]
    @Binding var selection: Item
    @ViewBuilder let title: (Item) -> Title
    @Namespace private var lens

    var body: some View {
        #if os(macOS)
        if #available(macOS 26.0, *), AppChrome.usesGlass {
            glassRow
        } else {
            systemPicker
        }
        #else
        systemPicker
        #endif
    }

    private var systemPicker: some View {
        Picker("View", selection: $selection) {
            ForEach(items) { title($0).tag($0) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    #if os(macOS)
    @available(macOS 26.0, *)
    private var glassRow: some View {
        GlassEffectContainer {
            HStack(spacing: 2) {
                ForEach(items) { segment($0) }
            }
            .padding(4)
            .glassEffect(.regular, in: Capsule())
        }
        .fixedSize()
    }

    private func segment(_ item: Item) -> some View {
        let chosen = item == selection
        return Button {
            withAnimation(.smooth(duration: 0.3)) { selection = item }
        } label: {
            title(item)
                .font(.body.weight(chosen ? .semibold : .regular))
                .foregroundStyle(chosen ? .primary : .secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background {
                    if chosen {
                        Capsule()
                            .fill(.primary.opacity(0.12))
                            .matchedGeometryEffect(id: "lens", in: lens)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
    #endif
}
