import SwiftUI

/// The iOS inset-grouped "card" look on every content screen
struct CardList<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        #if os(macOS)
        Form { content }
            .formStyle(.grouped)
            .formRowButtons()
        #else
        List { content }
            #if !os(tvOS)
            .listRowSpacing(0)
            #endif
            .bottomBarClearance()
        #endif
    }
}

extension View {
    @ViewBuilder
    func formRowButtons() -> some View {
        #if os(macOS)
        formRowButtonStyle()
        #else
        self
        #endif
    }
}

#if os(macOS)
/// Grouped form whose plain buttons read as rows
struct DesktopFormStyle: FormStyle {
    func makeBody(configuration: Configuration) -> some View {
        Form(configuration)
            .formStyle(.grouped)
            .formRowButtonStyle()
    }
}
#endif

extension View {
    /// Grouped form; on macOS plain buttons read as rows
    func groupedForm() -> some View {
        #if os(macOS)
        formStyle(DesktopFormStyle())
        #else
        formStyle(.grouped)
        #endif
    }
}
