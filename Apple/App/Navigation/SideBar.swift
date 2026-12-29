#if os(iOS)
import SwiftUI
import UIKit

enum SideBar {
    static let key = "barAtTheSide"

    /// Remembered, so folding does not move the sections
    struct Watch: ViewModifier {
        @AppStorage(SideBar.key) private var known = false

        func body(content: Content) -> some View {
            if #available(iOS 27.1, *) {
                content.background(Probe { if !known { known = true } })
            } else {
                content
            }
        }
    }

    @available(iOS 27.1, *)
    private struct Probe: UIViewRepresentable {
        let found: () -> Void

        final class Look: UIView {
            var found: (() -> Void)?

            override func layoutSubviews() {
                super.layoutSubviews()
                guard traitCollection.verticalBarEdge != .unspecified else { return }
                DispatchQueue.main.async { [found] in found?() }
            }
        }

        func makeUIView(context: Context) -> Look {
            let look = Look()
            look.isUserInteractionEnabled = false
            look.found = found
            look.registerForTraitChanges(
                UITraitCollection.systemTraitsAffectingVerticalBarEdge
            ) { (look: Look, _: UITraitCollection) in look.setNeedsLayout() }
            return look
        }

        func updateUIView(_ look: Look, context: Context) { look.found = found }
    }
}

struct SectionsInTurn<Page: View>: UIViewControllerRepresentable {
    let chosen: AppTab
    @ViewBuilder let page: (AppTab) -> Page

    final class Holder: UIViewController {
        private var pages: [AppTab: UIHostingController<AnyView>] = [:]

        func show(_ tab: AppTab, _ content: AnyView) {
            let old = children.first
            let new = pages[tab] ?? UIHostingController(rootView: content)
            pages[tab] = new
            new.rootView = content
            guard old !== new else { return }
            old?.willMove(toParent: nil)
            old?.view.removeFromSuperview()
            old?.removeFromParent()
            addChild(new)
            new.view.frame = view.bounds
            new.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(new.view)
            new.didMove(toParent: self)
        }
    }

    func makeUIViewController(context: Context) -> Holder { Holder() }

    func updateUIViewController(_ holder: Holder, context: Context) {
        holder.show(chosen, AnyView(page(chosen).environment(\.self, context.environment)))
    }
}
#endif
