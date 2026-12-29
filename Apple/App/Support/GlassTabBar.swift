#if os(iOS)
import SwiftUI
import UIKit

@available(iOS 26.0, *)
struct GlassTabBar: View {
    let buttons: [TabStrip.Button]
    /// Apple's low bar: the text beside the icon, or alone
    var isInline = true
    let chosen: Int?
    let identifier: String
    let probe: String
    let select: (Int) -> Void
    var menu: (Int) -> UIMenu? = { _ in nil }

    static func height(isInline: Bool) -> CGFloat { isInline ? 44 : 62 }

    var body: some View {
        Bar(bar: self).frame(height: Self.height(isInline: isInline))
    }

    private struct Bar: UIViewRepresentable {
        let bar: GlassTabBar

        func makeUIView(context: Context) -> GlassTabStripView {
            let view = GlassTabStripView()
            view.strip.spoken.accessibilityIdentifier = bar.identifier
            view.probe = bar.probe
            return view
        }

        func updateUIView(_ view: GlassTabStripView, context: Context) {
            view.strip.onSelect = bar.select
            view.menu = bar.menu
            view.show(bar.buttons, isInline: bar.isInline, chosen: bar.chosen)
        }
    }
}

/// Gives `TabStrip` its place and its buttons
@available(iOS 26.0, *)
final class GlassTabStripView: UIView {
    let strip = TabStrip()
    var menu: ((Int) -> UIMenu?)?
    /// Names this bar in `GRYONIXNEXUS_DEMO_SEGMENT_MENU`
    var probe = ""
    private var buttons: [TabStrip.Button] = []
    private var isInline = false
    private var chosen: Int?
    private var built = CGSize.zero
    private var settling: Task<Void, Never>?

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(strip)
        strip.onHold = { [weak self] index, box in self?.openMenu(index, over: box) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not from a nib") }

    func show(_ buttons: [TabStrip.Button], isInline: Bool, chosen: Int?) {
        if buttons != self.buttons || isInline != self.isInline {
            self.buttons = buttons
            self.isInline = isInline
            strip.traitOverrides.verticalSizeClass = isInline ? .compact : .regular
            strip.traitOverrides.horizontalSizeClass = .compact
            built = .zero
            setNeedsLayout()
        }
        self.chosen = chosen
        guard built != .zero, strip.chosen != chosen else { return }
        strip.chosen = chosen
        if let chosen { strip.reveal(chosen, animated: true) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, !buttons.isEmpty, built != bounds.size else { return }
        built = bounds.size
        UIView.performWithoutAnimation {
            let natural = isInline ? max(700, 170 * CGFloat(buttons.count)) : TabStrip.naturalWidth(of: buttons, isInline: false)
            strip.fill(buttons, width: natural, margin: 42, height: 83)
            place()
            strip.chosen = chosen
            if let chosen { strip.reveal(chosen, animated: false) }
        }
        settle()
    }

    /// No wider than the buttons: they stand close together
    private func place() {
        guard let row = strip.rowWidth else { return }
        let width = min(row, bounds.width)
        let frame = CGRect(x: (bounds.width - width) / 2, y: 0, width: width, height: bounds.height)
            .insetBy(dx: 0, dy: -TabStrip.rise)
        if strip.frame != frame { strip.frame = frame }
        strip.settle()
    }

    /// Apple's bar builds its parts over several frames
    private func settle() {
        settling?.cancel()
        settling = Task { [weak self] in
            for _ in 0..<8 {
                try? await Task.sleep(for: .milliseconds(40))
                guard !Task.isCancelled, let self else { return }
                if !self.strip.isMoving { self.place() }
            }
        }
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        strip.frame.insetBy(dx: 0, dy: TabStrip.rise).contains(point)
    }

    private func openMenu(_ index: Int, over box: CGRect) {
        guard window != nil, let menu = menu?(index) else { return }
        let seen = strip.convert(box, to: self).intersection(bounds)
        guard !seen.isNull else { return }
        SegmentMenuPresenter.shared.present(menu, under: convert(seen, to: nil))
    }

    #if DEBUG
    /// `GRYONIXNEXUS_DEMO_SEGMENT_MENU=sections:2` opens a button's menu without a finger
    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, let raw = ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_SEGMENT_MENU"],
              !probe.isEmpty, raw.hasPrefix(probe + ":"), let index = Int(raw.dropFirst(probe.count + 1)) else { return }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1200))
            guard let self, let box = self.strip.box(index) else { return }
            self.openMenu(index, over: box)
        }
    }
    #endif
}
#endif
