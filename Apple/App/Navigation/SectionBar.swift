#if os(iOS)
import SwiftUI
import UIKit

/// Scrolling strip over Apple's bar when it overflows
@available(iOS 26.0, *)
@MainActor
final class SectionBar: UIView {
    /// What Apple's own bar holds
    static let limit = 5

    var onSelect: ((AppTab) -> Void)?

    private let strip = TabStrip()
    /// The button set apart, in the same glass
    private let roundTrack: UIVisualEffectView = {
        let glass = UIGlassEffect(style: .regular)
        glass.isInteractive = true
        return UIVisualEffectView(effect: glass)
    }()
    private let roundImage = UIImageView()
    private var tabs: [AppTab] = []
    private var aside: AppTab?
    private var buttons: [TabStrip.Button] = []
    private var chosen: AppTab?
    private var place = CGRect.zero
    private var round: CGRect?
    private var roundButton: TabStrip.Button?
    private var hiddenGestures: [UIGestureRecognizer] = []
    /// Repeats the last `show` after a turn
    private var again: (() -> Void)?
    private var laidSize = CGSize.zero
    private var turning: Task<Void, Never>?

    private init(bar: UITabBar) {
        super.init(frame: bar.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(roundTrack)
        addSubview(strip)
        strip.onSelect = { [weak self] index in
            guard let self, self.tabs.indices.contains(index) else { return }
            self.choose(self.tabs[index])
        }
        roundTrack.cornerConfiguration = .capsule()
        roundTrack.contentView.addSubview(roundImage)
        roundTrack.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(chooseAside)))
        roundTrack.isAccessibilityElement = true
        strip.onHold = { [weak self] index, box in self?.openMenu(index, over: box) }
        isHidden = true
        bar.addSubview(self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not from a nib") }

    static func on(_ bar: UITabBar) -> SectionBar { found(in: bar) ?? SectionBar(bar: bar) }

    /// The strip, only while it covers the bar
    static func shown(in bar: UITabBar) -> SectionBar? { found(in: bar).flatMap { $0.isHidden ? nil : $0 } }

    private static func found(in bar: UITabBar) -> SectionBar? {
        bar.subviews.lazy.compactMap { $0 as? SectionBar }.first
    }

    // MARK: What it shows

    /// `aside` is the last of `tabs`
    func show(_ all: [AppTab], aside: AppTab?, chosen: AppTab, tunnelActive: Bool) {
        again = { [weak self] in
            guard let self, let chosen = self.chosen else { return }
            self.show(all, aside: aside, chosen: chosen, tunnelActive: tunnelActive)
        }
        let tabs = all.filter { $0 != aside }
        let moved = chosen != self.chosen, stood = !isHidden, stoodAt = place, held = self.tabs
        self.chosen = chosen
        guard all.count > Self.limit, build(tabs, aside: aside, tunnelActive: tunnelActive) else { return giveBack() }
        takeOver()
        let index = tabs.firstIndex(of: chosen)
        strip.chosen = index
        roundImage.tintColor = chosen == aside ? tintColor : .label
        roundTrack.accessibilityTraits = chosen == aside ? [.button, .selected] : .button
        if let index, moved || !stood || place != stoodAt || tabs != held {
            strip.reveal(index, animated: stood && place == stoodAt && !UIAccessibility.isReduceMotionEnabled)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidSize else { return }
        let isFirst = laidSize == .zero
        laidSize = bounds.size
        guard !isFirst, !isHidden else { return }
        turning?.cancel()
        turning = Task { [weak self] in
            for step in 0..<40 {
                guard !Task.isCancelled, let self else { return }
                self.again?()
                try? await Task.sleep(for: .milliseconds(step < 25 ? 16 : 40))
            }
        }
    }

    /// False when Apple's buttons are not found
    private func build(_ tabs: [AppTab], aside: AppTab?, tunnelActive: Bool) -> Bool {
        guard let bar = superview as? UITabBar else { return false }
        if bar.bounds.height > bar.bounds.width { return buildSide(tabs, aside: aside, tunnelActive: tunnelActive) }
        layDown()
        let groups = TabButtons.groups(in: bar.subviews.filter { $0 !== self })
        let alone = aside == nil ? nil : groups.first { $0.buttons.count == 1 }?.buttons[0]
        guard let group = groups.first(where: { $0.buttons.count == tabs.count })
                ?? groups.first(where: { $0.buttons.count > 1 && $0.buttons.count < tabs.count }),
              aside == nil || alone != nil else { return false }
        let row = group.parent, isInline = group.buttons.first.map(TabButtons.isInline) ?? false
        var round = alone.map { $0.convert($0.bounds, to: self) }
        var place = row.convert(row.bounds, to: self)
        var free = place.minX
        isWider = false
        guard place.width > 100, place.height > 30 else { return false }
        let buttons = tabs.map { button($0, tunnelActive) }, roundButton = aside.map { button($0, tunnelActive) }
        let natural = TabStrip.naturalWidth(of: buttons, isInline: isInline)
        if group.buttons.count < tabs.count {
            let gap: CGFloat = 8, beside = round.map { $0.width + gap } ?? 0
            let width = min(natural, bounds.width - 40 - beside)
            place = CGRect(x: (bounds.width - width - beside) / 2, y: place.minY, width: width, height: place.height)
            // Apple's place is no measure for this one.
            free = 21
            isWider = true
            round = round.map { CGRect(origin: CGPoint(x: place.maxX + gap, y: $0.minY), size: $0.size) }
        }
        guard place != self.place || buttons != self.buttons
                || round != self.round || roundButton != self.roundButton else {
            if !strip.isMoving { strip.settle() }
            return true
        }
        self.tabs = tabs
        self.place = place
        self.buttons = buttons
        self.aside = aside
        self.round = round
        self.roundButton = roundButton
        UIView.performWithoutAnimation {
            strip.frame = place.insetBy(dx: 0, dy: -TabStrip.rise)
            strip.fill(buttons, width: max(natural, place.width), margin: 2 * free, height: bar.bounds.height)
            drawRound(as: alone)
        }
        return true
    }

    private func button(_ tab: AppTab, _ tunnelActive: Bool) -> TabStrip.Button {
        TabStrip.Button(title: tab.localizedTitle,
                        iconName: tab.barIconName(tunnelActive: tunnelActive),
                        identifier: tab.barIdentifier)
    }

    // MARK: At the side

    private var stands = false
    /// Apple's buttons, under the strip in the same glass
    private weak var covered: UIView?
    /// Apple's round button, which stays
    private weak var roundBelow: UIView?

    private func uncover() {
        covered?.layer.mask = nil
        covered?.isUserInteractionEnabled = true
        covered?.accessibilityElementsHidden = false
        covered = nil
        if strip.superview !== self { addSubview(strip) }
    }

    private func layDown() {
        guard stands else { return }
        stands = false
        strip.lie()
        place = .zero
        uncover()
    }

    private func buildSide(_ tabs: [AppTab], aside: AppTab?, tunnelActive: Bool) -> Bool {
        guard let window, let bar = superview as? UITabBar else { return false }
        isWider = false
        showApples()
        let groups = TabButtons.groups(in: window.subviews, except: self)
        guard let row = groups.first(where: { $0.parent.bounds.height > 1.5 * $0.parent.bounds.width }),
              let platter = row.parent.superview, let box = platter.superview,
              !platter.isDescendant(of: bar) else {
            uncover()
            return false
        }
        // Their own container gives every touch to Apple's buttons.
        let glass = box.superview ?? box, place = row.parent.convert(row.parent.bounds, to: self)
        guard place.height > 100, place.width > 30 else { return false }
        let moved = covered !== platter || strip.superview !== glass
        if moved {
            uncover()
            covered = platter
            glass.addSubview(strip)
        }
        if platter.layer.mask == nil { platter.layer.mask = CALayer() }
        platter.isUserInteractionEnabled = false
        platter.accessibilityElementsHidden = true
        holdRound(groups.first { $0.buttons.count == 1 }?.parent.superview, aside: aside, of: bar)
        let buttons = tabs.map { button($0, tunnelActive) }
        guard moved || !stands || place != self.place || buttons != self.buttons else {
            if !strip.isMoving { strip.settle() }
            return true
        }
        stands = true
        self.tabs = tabs
        self.place = place
        self.buttons = buttons
        self.aside = aside
        round = nil
        roundButton = nil
        UIView.performWithoutAnimation {
            roundTrack.isHidden = true
            // Half a button at the end says there is more.
            strip.stand(in: row.parent.convert(row.parent.bounds, to: glass), buttons,
                        step: place.height / (CGFloat(max(row.buttons.count, 3)) + 0.5))
        }
        return true
    }

    private func holdRound(_ view: UIView?, aside: AppTab?, of bar: UITabBar) {
        guard aside != nil, let view, view !== roundBelow, view !== covered,
              let presenter = MenuInstaller.presenter(on: bar) else { return }
        roundBelow = view
        presenter.attach(to: view, of: bar)
    }

    /// The round button, where Apple's own stands
    private func drawRound(as alone: UIView?) {
        roundTrack.isHidden = round == nil
        guard let round, let roundButton, let alone else { return }
        let picture = TabButtons.first(UIImageView.self, in: alone)
        roundTrack.frame = round
        roundTrack.accessibilityLabel = roundButton.title
        roundTrack.accessibilityIdentifier = roundButton.identifier
        roundImage.image = roundButton.image?.withRenderingMode(.alwaysTemplate)
        roundImage.preferredSymbolConfiguration = picture?.preferredSymbolConfiguration
        roundImage.contentMode = .center
        roundImage.frame = picture.map { $0.convert($0.bounds, to: alone) } ?? CGRect(origin: .zero, size: round.size)
    }

    // MARK: Over Apple's buttons, and back

    private func takeOver() {
        guard let bar = superview as? UITabBar else { return }
        if bar.subviews.last !== self { bar.bringSubviewToFront(self) }
        // The bar rebuilds its parts, so this repeats.
        for v in bar.subviews where v !== self && v.layer.mask == nil { v.layer.mask = CALayer() }
        for l in glass(of: bar) where l.mask == nil { l.mask = CALayer() }
        clearApples(in: bar)
        for g in bar.gestureRecognizers ?? [] where g.isEnabled && !(g.delegate is TabBarMenuPresenter) {
            g.isEnabled = false
            hiddenGestures.append(g)
        }
        bar.accessibilityElements = stands ? nil : [strip.spoken] + (round == nil ? [] : [roundTrack])
        strip.accessibilityIdentifier = "shell.sections"
        isHidden = false
    }

    private var isWider = false
    private var cleared: [UIView] = []

    private func clearApples(in bar: UITabBar) {
        guard isWider else { return showApples() }
        for v in bar.subviews where v !== self && v.alpha > 0 {
            v.alpha = 0
            cleared.append(v)
        }
    }

    private func showApples() {
        for v in cleared { v.alpha = 1 }
        cleared = []
    }

    private func giveBack() {
        guard !isHidden, let bar = superview as? UITabBar else { return }
        for v in bar.subviews where v !== self { v.layer.mask = nil }
        for l in glass(of: bar) { l.mask = nil }
        showApples()
        uncover()
        for g in hiddenGestures { g.isEnabled = true }
        hiddenGestures = []
        bar.accessibilityElements = nil
        strip.accessibilityIdentifier = nil
        isHidden = true
    }

    private func glass(of bar: UITabBar) -> [CALayer] {
        bar.subviews.filter { $0 !== self }.flatMap(TabStrip.glass)
    }

    // MARK: Touches

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        !isHidden && !stands && (place.contains(point) || round?.contains(point) == true)
    }

    private func choose(_ tab: AppTab) {
        if tab == chosen { goToTop() } else { onSelect?(tab) }
    }

    @objc private func chooseAside() { aside.map(choose) }

    /// A long touch on the round button opens its menu
    func held(at point: CGPoint) {
        let round = stands ? roundBelow.map { $0.convert($0.bounds, to: self) } : self.round
        guard let round, round.contains(point), let aside, let bar = superview as? UITabBar else { return }
        MenuInstaller.presenter(on: bar)?.open(for: aside, over: convert(round, to: bar), in: bar)
    }

    /// The buttons in sight, for the long-touch menu
    var slots: [TabBarMenuPresenter.Slot] {
        let apart = round.flatMap { box in
            roundButton.map { TabBarMenuPresenter.Slot(frame: box, title: $0.title) }
        }
        return tabs.indices.compactMap { index in
            guard let box = strip.box(index).map({ strip.convert($0, to: self).intersection(place) }),
                  !box.isNull, box.width > 1 else { return nil }
            return TabBarMenuPresenter.Slot(frame: box, title: tabs[index].localizedTitle)
        } + (apart.map { [$0] } ?? [])
    }

    private func openMenu(_ index: Int, over box: CGRect) {
        guard tabs.indices.contains(index), let bar = superview as? UITabBar else { return }
        MenuInstaller.presenter(on: bar)?
            .open(for: tabs[index], over: strip.convert(box, to: bar).intersection(place), in: bar)
    }

    /// The chosen section again: first page, then first line
    private func goToTop() {
        guard let controller = (superview as? UITabBar)?.delegate as? UITabBarController,
              let page = controller.selectedViewController else { return }
        let stack = Self.stack(in: page)
        if let stack, stack.viewControllers.count > 1 {
            stack.popToRootViewController(animated: true)
            return
        }
        var queue: [UIView] = [stack?.topViewController?.view ?? page.view]
        while !queue.isEmpty {
            let view = queue.removeFirst()
            if let list = view as? UIScrollView, list.scrollsToTop, list.isScrollEnabled,
               list.bounds.height > 200, list.contentSize.height > list.bounds.height {
                list.setContentOffset(CGPoint(x: list.contentOffset.x, y: -list.adjustedContentInset.top),
                                      animated: true)
                return
            }
            queue.append(contentsOf: view.subviews)
        }
    }

    private static func stack(in controller: UIViewController) -> UINavigationController? {
        (controller as? UINavigationController)
            ?? controller.children.lazy.compactMap { stack(in: $0) }.first
    }
}

extension View {
    /// From iOS 26 the bar scrolls instead of showing "More"
    @ViewBuilder
    func scrollingSectionBar(tabs: [AppTab], aside: AppTab?, chosen: AppTab, tunnelActive: Bool,
                             select: @escaping (AppTab) -> Void) -> some View {
        if #available(iOS 26.0, *) {
            modifier(ScrollingSectionBar(tabs: tabs, aside: aside, chosen: chosen, tunnelActive: tunnelActive, select: select))
        } else {
            self
        }
    }
}

/// Keeps the scrolling bar in step with the sections
@available(iOS 26.0, *)
struct ScrollingSectionBar: ViewModifier {
    let tabs: [AppTab]
    let aside: AppTab?
    let chosen: AppTab
    let tunnelActive: Bool
    let select: (AppTab) -> Void
    @ObservedObject private var overflow = ShellOverflow.shared
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var textSize
    @AppStorage(SideBar.key) private var hasSideBar = false

    private var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    func body(content: Content) -> some View {
        content
            .modifier(WholeBar(on: isPhone && !hasSideBar && tabs.count > SectionBar.limit, tabs: tabs))
            .onChange(of: chosen) { show() }
            .task(id: "\(tabs) \(String(describing: aside)) \(chosen) \(tunnelActive) \(overflow.screensOwningBottom) \(phase) \(textSize)") {
                guard isPhone else { return }
                // Apple's bar builds its parts over several frames.
                for step in 0..<30 {
                    if Task.isCancelled { return }
                    show()
                    try? await Task.sleep(for: .milliseconds(step < 10 ? 16 : 60))
                }
            }
    }

    private func show() {
        guard isPhone, let bar = MenuInstaller.tabBar() else { return }
        let sections = SectionBar.on(bar)
        sections.onSelect = select
        sections.show(tabs, aside: aside, chosen: chosen, tunnelActive: tunnelActive)
    }
}

/// Tells the controller it is wide, so "More" never appears
@available(iOS 26.0, *)
private struct WholeBar: ViewModifier {
    let on: Bool
    let tabs: [AppTab]

    func body(content: Content) -> some View {
        content.background(Early { applyNow() }).task(id: "\(on) \(tabs)") {
            for step in 0..<40 {
                if applyNow(), step > 10 { return }
                try? await Task.sleep(for: .milliseconds(step < 5 ? 10 : 50))
                if Task.isCancelled { return }
            }
        }
    }

    /// Runs before the first frame, else "More" flashes
    private struct Early: UIViewRepresentable {
        let run: () -> Void

        final class Probe: UIView {
            var run: (() -> Void)?
            override func didMoveToWindow() {
                super.didMoveToWindow()
                if window != nil { run?() }
            }
            override func layoutSubviews() {
                super.layoutSubviews()
                run?()
            }
        }

        func makeUIView(context: Context) -> Probe {
            let view = Probe()
            view.isUserInteractionEnabled = false
            view.run = run
            return view
        }

        func updateUIView(_ view: Probe, context: Context) { view.run = run }
    }

    @discardableResult
    private func applyNow() -> Bool {
        guard let controller = MenuInstaller.tabBar()?.delegate as? UITabBarController else { return false }
        // A wide screen shows every section by itself.
        if on, controller.view.window?.traitCollection.horizontalSizeClass != .regular {
            narrowAllButController(controller)
        } else {
            giveBack(controller)
        }
        return true
    }

    private func narrowAllButController(_ controller: UITabBarController) {
        for page in controller.children where !Self.isSet(page.traitOverrides) {
            page.traitOverrides.horizontalSizeClass = .compact
        }
        guard !Self.isSet(controller.traitOverrides) else { return }
        controller.tabBar.traitOverrides.horizontalSizeClass = .compact
        controller.traitOverrides.horizontalSizeClass = .regular
    }

    private func giveBack(_ controller: UITabBarController) {
        guard Self.isSet(controller.traitOverrides) else { return }
        controller.traitOverrides.remove(UITraitHorizontalSizeClass.self)
        controller.tabBar.traitOverrides.remove(UITraitHorizontalSizeClass.self)
        for page in controller.children { page.traitOverrides.remove(UITraitHorizontalSizeClass.self) }
    }

    private static func isSet(_ overrides: UITraitOverrides) -> Bool {
        overrides.contains(UITraitHorizontalSizeClass.self)
    }
}
#endif
