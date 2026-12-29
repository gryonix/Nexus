import SwiftUI

/// Pages a server column shows over its root
@MainActor
final class PanePushes: ObservableObject {
    struct Page: Identifiable {
        let id: UUID
        let view: AnyView
        let onPop: () -> Void
    }

    @Published private(set) var pages: [Page] = []

    func push(_ token: UUID, view: AnyView, onPop: @escaping () -> Void = {}) {
        guard !pages.contains(where: { $0.id == token }) else { return }
        pages.append(Page(id: token, view: view, onPop: onPop))
    }

    /// Pops a page and everything above it
    func pop(_ token: UUID, notifies: Bool = true) {
        guard let index = pages.firstIndex(where: { $0.id == token }) else { return }
        let gone = Array(pages[index...].reversed())
        pages.removeSubrange(index...)
        gone.filter { notifies || $0.id != token }.forEach { $0.onPop() }
    }

    func popTop() {
        if let top = pages.last { pop(top.id) }
    }
}

/// The server column's own page stack
struct PaneStackHost<Root: View>: View {
    @ViewBuilder let root: () -> Root
    @StateObject private var pushes = PanePushes()

    private var covered: Bool { !pushes.pages.isEmpty }

    var body: some View {
        ZStack {
            root()
                .environment(\.panePageOnTop, covered)
                .opacity(covered ? 0 : 1)
                .allowsHitTesting(!covered)
                .accessibilityHidden(covered)
            if let top = pushes.pages.last {
                page(top)
            }
        }
        .animation(.smooth(duration: 0.3), value: pushes.pages.map(\.id))
        .environment(\.panePushes, pushes)
    }

    private func page(_ top: PanePushes.Page) -> some View {
        VStack(spacing: 0) {
            backBar
            top.view
                .environment(\.panePushed, true)
                .environment(\.sidePaneClose) { pushes.pop(top.id) }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(.background)
        .closesOnEscape { pushes.popTop() }
        .id(top.id)
        .transition(.move(edge: .trailing))
    }

    private var backBar: some View {
        HStack {
            Button { pushes.popTop() } label: {
                Label("Back", systemImage: "chevron.left")
            }
            .secondaryActionButtonStyle()
            #if !os(tvOS)
            .keyboardShortcut("[", modifiers: .command)
            #endif
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}

private extension View {
    @ViewBuilder
    func closesOnEscape(_ close: @escaping () -> Void) -> some View {
        #if os(macOS)
        onExitCommand(perform: close)
        #else
        self
        #endif
    }
}

/// A navigation stack, unless already a column page
struct PaneStack<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.panePushed) private var pushed

    var body: some View {
        if pushed {
            content()
        } else {
            NavigationStack { content() }
        }
    }
}

/// A navigation link that stays inside a server column
struct PaneLink<Destination: View, Title: View>: View {
    let destination: () -> Destination
    let title: Title

    @Environment(\.panePushes) private var pushes

    init(@ViewBuilder destination: @escaping () -> Destination, @ViewBuilder label: () -> Title) {
        self.destination = destination
        self.title = label()
    }

    var body: some View {
        if let pushes {
            Button {
                pushes.push(UUID(), view: AnyView(destination()))
            } label: {
                HStack {
                    title
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(destination: destination, label: { title })
        }
    }
}

extension PaneLink where Title == Text {
    init(_ titleKey: LocalizedStringKey, @ViewBuilder destination: @escaping () -> Destination) {
        self.init(destination: destination) { Text(titleKey) }
    }

    @_disfavoredOverload
    init<S: StringProtocol>(_ title: S, @ViewBuilder destination: @escaping () -> Destination) {
        self.init(destination: destination) { Text(title) }
    }
}

/// Closes a column page, else the presented screen
@propertyWrapper
struct PaneDismiss: DynamicProperty {
    @Environment(\.dismiss) private var system
    @Environment(\.panePushed) private var pushed
    @Environment(\.sidePaneClose) private var close

    var wrappedValue: PaneDismissAction {
        PaneDismissAction(pop: pushed ? close : nil, system: system)
    }
}

struct PaneDismissAction {
    let pop: (() -> Void)?
    let system: DismissAction

    func callAsFunction() {
        if let pop { pop() } else { system() }
    }
}

/// How a page opens outside a server column
private enum PaneFallback {
    case sheet, push
}

extension View {
    /// A sheet, or a column page inside a server column
    func paneSheet<Page: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil,
                               @ViewBuilder content: @escaping () -> Page) -> some View {
        modifier(PaneFlagPage(isPresented: isPresented, onDismiss: onDismiss, fallback: .sheet, page: content))
    }

    /// An item sheet, or a page in a server column
    func paneSheet<Item: Identifiable, Page: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil,
                                                   @ViewBuilder content: @escaping (Item) -> Page) -> some View {
        modifier(PaneItemSheet(item: item, onDismiss: onDismiss, page: content))
    }

    /// A pushed page, kept inside a server column
    func paneDestination<Page: View>(isPresented: Binding<Bool>,
                                     @ViewBuilder destination: @escaping () -> Page) -> some View {
        modifier(PaneFlagPage(isPresented: isPresented, onDismiss: nil, fallback: .push, page: destination))
    }

    /// A pushed item page, kept inside a server column
    func paneDestination<Item: Hashable, Page: View>(item: Binding<Item?>,
                                                     @ViewBuilder destination: @escaping (Item) -> Page) -> some View {
        modifier(PaneItemDestination(item: item, page: destination))
    }
}

private struct PaneFlagPage<Page: View>: ViewModifier {
    @Binding var isPresented: Bool
    let onDismiss: (() -> Void)?
    let fallback: PaneFallback
    let page: () -> Page

    @Environment(\.panePushes) private var pushes
    @State private var token = UUID()

    func body(content: Content) -> some View {
        if let pushes {
            content.onChange(of: isPresented, initial: true) { _, shown in
                guard shown else { return pushes.pop(token) }
                pushes.push(token, view: AnyView(page())) {
                    isPresented = false
                    onDismiss?()
                }
            }
        } else if fallback == .sheet {
            content.sheet(isPresented: $isPresented, onDismiss: onDismiss, content: page)
        } else {
            content.navigationDestination(isPresented: $isPresented, destination: page)
        }
    }
}

private struct PaneItemSheet<Item: Identifiable, Page: View>: ViewModifier {
    @Binding var item: Item?
    let onDismiss: (() -> Void)?
    let page: (Item) -> Page

    @Environment(\.panePushes) private var pushes
    @State private var token = UUID()

    func body(content: Content) -> some View {
        if let pushes {
            content.onChange(of: item?.id, initial: true) { _, _ in
                PaneItemPush.follow(item, in: pushes, token: token, page: page) {
                    item = nil
                    onDismiss?()
                }
            }
        } else {
            content.sheet(item: $item, onDismiss: onDismiss, content: page)
        }
    }
}

private struct PaneItemDestination<Item: Hashable, Page: View>: ViewModifier {
    @Binding var item: Item?
    let page: (Item) -> Page

    @Environment(\.panePushes) private var pushes
    @State private var token = UUID()

    func body(content: Content) -> some View {
        if let pushes {
            content.onChange(of: item, initial: true) { _, _ in
                PaneItemPush.follow(item, in: pushes, token: token, page: page) { item = nil }
            }
        } else {
            content.navigationDestination(item: $item, destination: page)
        }
    }
}

/// Shows the page for the current item, or none
@MainActor
private enum PaneItemPush {
    static func follow<Item, Page: View>(_ item: Item?, in pushes: PanePushes, token: UUID,
                                         page: (Item) -> Page, onPop: @escaping () -> Void) {
        guard let item else { return pushes.pop(token) }
        pushes.pop(token, notifies: false)
        pushes.push(token, view: AnyView(page(item)), onPop: onPop)
    }
}

private struct PanePushesKey: EnvironmentKey {
    static let defaultValue: PanePushes? = nil
}

private struct PanePushedKey: EnvironmentKey {
    static let defaultValue = false
}

private struct PanePageOnTopKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var panePushes: PanePushes? {
        get { self[PanePushesKey.self] }
        set { self[PanePushesKey.self] = newValue }
    }

    /// Shown as a column page
    var panePushed: Bool {
        get { self[PanePushedKey.self] }
        set { self[PanePushedKey.self] = newValue }
    }

    /// A column page covers this view
    var panePageOnTop: Bool {
        get { self[PanePageOnTopKey.self] }
        set { self[PanePageOnTopKey.self] = newValue }
    }
}
