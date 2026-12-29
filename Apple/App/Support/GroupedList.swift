import SwiftUI

/// List drawn as a grouped form on macOS
struct GroupedList<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        #if os(macOS)
        Form { content }
            .formStyle(.grouped)
            .formRowButtons()
        #else
        List { content }
        #endif
    }
}
