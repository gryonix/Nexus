#if os(iOS)
import UIKit

/// Apple's own tab bar inside a scrolling strip of glass
@available(iOS 26.0, *)
@MainActor
final class TabStrip: UIView {
    /// Room above and below for the lifted glass
    static let rise: CGFloat = 20

    var onSelect: ((Int) -> Void)?
    /// A long touch: the button and its box here
    var onHold: ((Int, CGRect) -> Void)?

    private let track = UIVisualEffectView(effect: UIGlassEffect(style: .regular))
    private let clip = UIView(), clipMask = CAShapeLayer(), scroll = Scroll(), bar = UITabBar()
    private let glowMask = CAShapeLayer()
    /// Standing, icons fade at the ends
    private let fade = CAGradientLayer()
    /// Keeps the bar's glass in a group of its own
    private let apart = UIVisualEffectView(effect: UIGlassContainerEffect())
    private let tap = TapGate(), pull = Pull()
    private let hold = UILongPressGestureRecognizer()
    private var guarded: [ObjectIdentifier] = []
    /// A pull runs, and the button it began on
    private var wasPulled = false
    private var touched: Int?

    override init(frame: CGRect) {
        super.init(frame: frame)
        traitOverrides.horizontalSizeClass = .compact
        track.cornerConfiguration = .capsule()
        track.isUserInteractionEnabled = false
        addSubview(track)
        addSubview(clip)
        clip.layer.mask = clipMask
        clip.addSubview(scroll)
        scroll.addSubview(apart)
        apart.contentView.addSubview(bar)
        setUpScroll()
        setUpBar()
        setUpTouches()
    }

    private func setUpScroll() {
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.scrollsToTop = false
        scroll.clipsToBounds = false
        scroll.delegate = self
    }

    /// `titleShift` takes back the room of an empty icon
    private func setUpBar(titleShift: CGFloat = 0) {
        let clear = UITabBarAppearance()
        clear.configureWithTransparentBackground()
        for look in [clear.inlineLayoutAppearance, clear.compactInlineLayoutAppearance] {
            for state in [look.normal, look.selected] { state.titlePositionAdjustment.horizontal = titleShift }
        }
        bar.standardAppearance = clear
        bar.scrollEdgeAppearance = clear
        bar.delegate = self
    }

    private func setUpTouches() {
        tap.isOnDrop = { [weak self] in self?.isOnDrop($0) ?? false }
        pull.isOnDrop = { [weak self] point in
            self?.wasPulled = false
            return self?.isOnDrop(point) ?? false
        }
        pull.addTarget(self, action: #selector(pulled))
        hold.minimumPressDuration = 0.45
        hold.addTarget(self, action: #selector(held(_:)))
        for g in [tap, pull, hold] as [UIGestureRecognizer] {
            g.cancelsTouchesInView = false
            g.delaysTouchesEnded = false
            g.delegate = self
            addGestureRecognizer(g)
        }
        // Scrolling waits to know what the finger holds.
        scroll.panGestureRecognizer.require(toFail: pull)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not from a nib") }

    // MARK: Buttons

    struct Button: Equatable {
        let title: String
        let iconName: String
        let identifier: String
        /// Read aloud, also when no title is shown
        var spoken: String?

        /// Standing: the icon upright, this much larger, no title
        var turned: CGFloat?

        var shownTitle: String? { title.isEmpty || turned != nil ? nil : title }

        private static let nothing = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }

        var image: UIImage? {
            guard let turned else { return plain }
            let how = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
            guard let icon = UIImage(systemName: iconName, withConfiguration: how) ?? plain else { return nil }
            return TabStrip.upright(icon, larger: turned * min(1, 26 / icon.size.height))
        }

        private var plain: UIImage? {
            iconName.isEmpty ? Self.nothing : UIImage(systemName: iconName)
                ?? UIImage(named: iconName)?.withRenderingMode(.alwaysTemplate)
        }
    }

    /// The height of Apple's bar at the bottom
    private static let lying: CGFloat = 62

    /// Turns the whole strip by a quarter into `place`
    func stand(in place: CGRect, _ buttons: [Button], step: CGFloat) {
        let scale = place.width / Self.lying
        transform = .identity
        traitOverrides.verticalSizeClass = .regular
        updateTraitsIfNeeded()
        bounds = CGRect(x: 0, y: 0, width: place.height / scale, height: Self.lying + 2 * Self.rise)
        center = CGPoint(x: place.midX, y: place.midY)
        transform = CGAffineTransform(rotationAngle: .pi / 2).scaledBy(x: scale, y: scale)
        let turned = buttons.map { button in
            Button(title: button.title, iconName: button.iconName, identifier: button.identifier,
                   spoken: button.title, turned: 1 / scale)
        }
        fill(turned, width: max(CGFloat(buttons.count) * step / scale + 8, bounds.width), margin: 0, height: 83)
        // Apple's own glass is around it.
        track.isHidden = true
        if clip.layer.mask !== fade {
            fade.startPoint = CGPoint(x: 0, y: 0.5)
            fade.endPoint = CGPoint(x: 1, y: 0.5)
            clip.layer.mask = fade
            fade.mask = clipMask
        }
        scrolled()
    }

    func lie() {
        transform = .identity
        track.isHidden = false
        fade.mask = nil
        clip.layer.mask = clipMask
        traitOverrides.remove(UITraitVerticalSizeClass.self)
        updateTraitsIfNeeded()
    }

    private nonisolated static func upright(_ image: UIImage, larger: CGFloat) -> UIImage {
        let size = CGSize(width: image.size.height * larger, height: image.size.width * larger)
        return UIGraphicsImageRenderer(size: size).image { context in
            context.cgContext.translateBy(x: size.width / 2, y: size.height / 2)
            context.cgContext.rotate(by: -.pi / 2)
            context.cgContext.scaleBy(x: larger, y: larger)
            image.draw(at: CGPoint(x: -image.size.width / 2, y: -image.size.height / 2))
        }.withRenderingMode(.alwaysTemplate)
    }

    private func fadeEnds() {
        guard clip.layer.mask === fade else { return }
        func clear(_ hidden: CGFloat) -> CGColor {
            UIColor.black.withAlphaComponent(1 - min(1, max(0, hidden / 20))).cgColor
        }
        let soft = min(0.4, 28 / bounds.width), solid = UIColor.black.cgColor
        fade.frame = bounds
        fade.colors = [clear(scroll.contentOffset.x), solid, solid, clear(most - scroll.contentOffset.x)]
        fade.locations = [0.02, soft, 1 - soft, 0.98].map { NSNumber(value: $0) }
    }

    /// `margin` is the free room beside Apple's buttons, both sides
    func fill(_ buttons: [Button], width: CGFloat, margin: CGFloat, height: CGFloat) {
        let old = bar.items ?? []
        setUpBar(titleShift: buttons.allSatisfy(\.iconName.isEmpty) ? -2.3 : 0)
        if old.map(\.accessibilityIdentifier) == buttons.map(\.identifier) {
            for (item, button) in zip(old, buttons) {
                item.accessibilityLabel = button.spoken
                if item.title != button.shownTitle { item.title = button.shownTitle }
                item.image = button.image
            }
        } else {
            bar.items = buttons.enumerated().map { index, button in
                let item = UITabBarItem(title: button.shownTitle, image: button.image, tag: index)
                item.accessibilityIdentifier = button.identifier
                item.accessibilityLabel = button.spoken
                return item
            }
        }
        rest()
        bar.frame.size = CGSize(width: width + margin, height: height)
        bar.layoutIfNeeded()
        need = width
        settle()
    }

    /// How wide the row of buttons is to be
    private var need: CGFloat = 0

    /// What the buttons need to stand without cutting a title
    static func naturalWidth(of buttons: [Button], isInline: Bool) -> CGFloat {
        let font = UIFont.systemFont(ofSize: isInline ? 13 : 10, weight: .semibold)
        return buttons.map { button in
            guard !button.title.isEmpty else { return 58 }
            let title = ceil((button.title as NSString).size(withAttributes: [.font: font]).width)
            return isInline ? title + 62 : max(64, title + 18)
        }.reduce(8, +)
    }

    var chosen: Int? {
        get { bar.selectedItem?.tag }
        set {
            let item = newValue.flatMap { n in bar.items?.first { $0.tag == n } }
            if bar.selectedItem !== item { bar.selectedItem = item }
        }
    }

    /// For VoiceOver, in place of the bar below
    var spoken: UIView { bar }

    private var row: (parent: UIView, buttons: [UIView])? { TabButtons.groups(in: bar.subviews).first }

    /// How wide Apple has laid the buttons
    var rowWidth: CGFloat? { row?.parent.bounds.width }

    /// A button's box here, also when scrolled out of sight
    func box(_ i: Int) -> CGRect? {
        guard let all = row?.buttons, all.indices.contains(i) else { return nil }
        let button = effectiveUserInterfaceLayoutDirection == .rightToLeft ? all[all.count - 1 - i] : all[i]
        return button.convert(button.bounds, to: self)
    }

    private var strip: CGRect { bounds.insetBy(dx: 0, dy: Self.rise) }

    /// Lays Apple's row of buttons exactly over the strip
    func settle() {
        UIView.performWithoutAnimation {
            if !isMoving { track.frame = strip }
            clip.frame = bounds
            if scroll.frame != bounds { scroll.frame = bounds }
            bar.layoutIfNeeded()
            // Lying down, the bar keeps more room free.
            if let short = row.map({ need - $0.parent.bounds.width }), short > 0.5, bar.frame.width < 2 * need {
                bar.frame.size.width += short
                bar.layoutIfNeeded()
            }
            guard let row else { return }
            let at = row.parent.convert(row.parent.bounds, to: bar)
            let origin = CGPoint(x: -at.minX, y: Self.rise - at.minY)
            if bar.frame.origin != origin { bar.frame.origin = origin }
            let size = CGSize(width: max(at.width, strip.width), height: bounds.height)
            if scroll.contentSize != size { scroll.contentSize = size }
            let all = CGRect(origin: .zero, size: size)
            if apart.frame != all { apart.frame = all }
            let scrolls = most > 0
            scroll.isScrollEnabled = scrolls
            tap.isEnabled = scrolls
            guardGestures()
            scrolled()
        }
    }

    /// Apple's touches wait for the gate
    private func guardGestures() {
        for g in bar.gestureRecognizers ?? [] where !guarded.contains(ObjectIdentifier(g)) {
            guarded.append(ObjectIdentifier(g))
            g.require(toFail: tap)
        }
    }

    /// Ends all motion of the old size
    private func rest() {
        stopGliding()
        swell?.invalidate()
        swell = nil
        still = 0
        track.transform = .identity
    }

    /// Takes away the bar's own glass
    private static func bare(_ v: UIView) {
        for l in glass(of: v) {
            // A touch unhides the layer; the empty mask stays.
            if l.mask == nil { l.mask = CALayer() }
            if !l.isHidden { l.isHidden = true }
        }
    }

    /// The layers with the glass behind a part
    static func glass(of v: UIView) -> [CALayer] {
        layers(of: v, "GlassGroup")
    }

    private static func layers(of v: UIView, _ kind: String) -> [CALayer] {
        ((v.layer.sublayers ?? []) + (v.layer.superlayer?.sublayers ?? [])).filter { l in l.delegate.map { String(describing: type(of: $0)).contains(kind) } ?? false }
    }

    // MARK: Scrolling

    private var most: CGFloat { max(0, scroll.contentSize.width - scroll.bounds.width) }

    /// Scrolls a button and a bit of the next in
    func reveal(_ i: Int, animated: Bool) {
        guard let s = box(i)?.offsetBy(dx: scroll.contentOffset.x, dy: 0) else { return }
        let more: CGFloat = 34
        var x = scroll.contentOffset.x
        if s.minX - more < x { x = s.minX - more }
        if s.maxX + more > x + scroll.bounds.width { x = s.maxX + more - scroll.bounds.width }
        let to = CGPoint(x: min(max(0, x), most), y: 0)
        guard to != scroll.contentOffset else { return }
        guard animated, window != nil, !UIAccessibility.isReduceMotionEnabled else { stopGliding(); scroll.contentOffset = to; return }
        glide(to: to.x)
    }

    private var gliding: CADisplayLink?, goal: CGFloat = 0, pace: CGFloat = 0

    private func glide(to x: CGFloat) {
        goal = x
        guard gliding == nil else { return }
        pace = 0
        let link = CADisplayLink(target: Gliding(self), selector: #selector(Gliding.step))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        gliding = link
    }

    private func stopGliding() { gliding?.invalidate(); gliding = nil }

    private final class Gliding {
        weak var strip: TabStrip?
        init(_ strip: TabStrip) { self.strip = strip }
        @MainActor @objc func step(_ link: CADisplayLink) { if let strip { strip.glided(link.targetTimestamp - link.timestamp) } else { link.invalidate() } }
    }

    private func glided(_ time: CFTimeInterval) {
        // The finger has it.
        if scroll.isTracking || grip != nil { return stopGliding() }
        let t = CGFloat(min(time, 1.0 / 30)), w: CGFloat = 2 * .pi / 0.5, away = scroll.contentOffset.x - goal
        let push = (pace + w * away) * t, fade = exp(-w * t), left = (away + push) * fade
        pace = (pace - w * push) * fade
        if abs(left) < 0.3 && abs(pace) < 6 { stopGliding(); scroll.contentOffset.x = goal } else { scroll.contentOffset.x = goal + left }
    }

    /// Clips at the round ends, leaves room above
    private func scrolled() {
        guard strip.width > 0 else { return }
        let strip = track.frame, r = strip.height / 2
        func end(_ hidden: CGFloat) -> CGFloat { -Self.rise + (r + Self.rise) * min(1, max(0, hidden / 14)) }
        let left = end(scroll.contentOffset.x), right = end(most - scroll.contentOffset.x)
        let path = UIBezierPath(roundedRect: strip, cornerRadius: r)
        path.append(UIBezierPath(rect: CGRect(x: left, y: -Self.rise, width: bounds.width - left - right, height: bounds.height + 2 * Self.rise)))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        clipMask.frame = bounds
        clipMask.path = path.cgPath
        fadeEnds()
        spreadGlow()
        CATransaction.commit()
        for v in [apart, apart.contentView, bar] + bar.subviews { Self.bare(v) }
    }

    private func spreadGlow() {
        guard let platter = row?.parent.superview,
              let glow = Self.layers(of: platter, "GlowContainer").first?.delegate as? UIView else { return }
        let more = bounds.width, wide = CGRect(x: -more, y: 0, width: platter.bounds.width + 2 * more, height: platter.bounds.height)
        if glow.frame != wide || glow.bounds.origin.x != -more {
            glow.frame = wide
            // Keeps its content under the finger.
            glow.bounds.origin.x = -more
            glow.subviews.first?.frame = wide
        }
        // Only inside the glass.
        var glass = platter.convert(track.frame, from: self)
        if let by = swelling, let rest = row?.parent.bounds.size {
            let x = 1 + by.width / rest.width, y = 1 + by.height / rest.height, mid = CGPoint(x: platter.bounds.midX, y: platter.bounds.midY)
            glass = CGRect(x: mid.x + (glass.minX - mid.x) / x, y: mid.y + (glass.minY - mid.y) / y, width: glass.width / x, height: glass.height / y)
        }
        glowMask.path = UIBezierPath(roundedRect: glass, cornerRadius: glass.height / 2).cgPath
        if glow.layer.mask !== glowMask { glow.layer.mask = glowMask }
    }

    // MARK: Swelling

    private var swell: CADisplayLink?, still = 0
    /// From a touch until the glass rests
    var isMoving: Bool { swell != nil }

    /// Apple's bar swells under a finger; this glass follows
    private func followSwelling() {
        still = 0
        guard swell == nil else { return }
        let link = CADisplayLink(target: Swelling(self), selector: #selector(Swelling.step))
        link.add(to: .main, forMode: .common)
        swell = link
    }

    private final class Swelling {
        weak var strip: TabStrip?
        init(_ strip: TabStrip) { self.strip = strip }
        @MainActor @objc func step(_ link: CADisplayLink) { if let strip { strip.swollen() } else { link.invalidate() } }
    }

    private func swollen() {
        let by = swelling
        still = by == nil ? still + 1 : 0
        UIView.performWithoutAnimation {
            track.transform = by.map {
                CGAffineTransform(scaleX: 1 + min($0.width, 8) / max(strip.width, 1), y: 1 + $0.height / max(strip.height, 1))
            } ?? .identity
        }
        scrolled()
        guard still > 60, tap.numberOfTouches == 0, pull.numberOfTouches == 0 else { return }
        swell?.invalidate()
        swell = nil
        settle()
    }

    /// Points the bar gained; only its content shows them
    private var swelling: CGSize? {
        guard let row, let shown = row.parent.layer.presentation(), let outside = layer.presentation() else { return nil }
        let now = shown.convert(shown.bounds, to: outside).size, rest = row.parent.bounds.size
        guard rest.width > 0, abs(now.width / rest.width - 1) > 0.0002 else { return nil }
        return CGSize(width: now.width - rest.width, height: now.height - rest.height)
    }

    // MARK: Touches

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { strip.contains(point) }

    private func isOnDrop(_ p: CGPoint) -> Bool {
        followSwelling()
        return chosen.flatMap(box)?.contains(p) ?? false
    }

    private var grip: (x: CGFloat, offset: CGFloat)?

    /// The strip follows the finger that holds the glass
    @objc private func pulled(_ g: Pull) {
        let x = g.location(in: self).x
        switch g.state {
        case .began:
            wasPulled = true
            touched = chosen
            grip = (g.start.x, scroll.contentOffset.x)
        case .changed:
            guard let grip else { return }
            let edge: CGFloat = 44
            let way = x > grip.x ? max(edge, strip.width - edge - grip.x) : max(edge, grip.x - edge)
            let part = min(1, abs(x - grip.x) / way)
            scroll.contentOffset.x = grip.offset + ((x > grip.x ? most : 0) - grip.offset) * part
        default: grip = nil
        }
    }

    /// Hands a long touch over to the menu
    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, let onHold else { return }
        let p = g.location(in: self)
        let hit = (bar.items ?? []).indices.lazy
            .compactMap { i in self.box(i).map { (i, $0) } }.first { $0.1.contains(p) }
        guard let hit else { return }
        tap.swallow()
        for g in [pull] + (bar.gestureRecognizers ?? []) where g.isEnabled {
            g.isEnabled = false
            g.isEnabled = true
        }
        onHold(hit.0, hit.1)
    }

    /// Scrolls also when the finger lands on a button
    private final class Scroll: UIScrollView, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { g === panGestureRecognizer }
        override func touchesShouldCancel(in view: UIView) -> Bool { true }
    }

    /// Holds Apple's touch back until the finger lifts unmoved
    private final class TapGate: UIGestureRecognizer {
        var isOnDrop: ((CGPoint) -> Bool)?
        private var start = CGPoint.zero
        /// Keeps the running touch from the bar
        func swallow() { if state == .possible, numberOfTouches > 0 { state = .began } }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            start = location(in: view)
            if isOnDrop?(start) == true { state = .failed }
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            let p = location(in: view)
            if state == .possible, hypot(p.x - start.x, p.y - start.y) > 8 { state = .began } else if state != .possible { state = .changed }
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { state = state == .possible ? .failed : .ended }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .cancelled }
        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    }

    /// The finger that took the glass itself
    private final class Pull: UIGestureRecognizer {
        var isOnDrop: ((CGPoint) -> Bool)?
        private(set) var start = CGPoint.zero
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            start = location(in: view)
            if isOnDrop?(start) != true { state = .failed }
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            if state == .possible { if abs(location(in: view).x - start.x) > 4 { state = .began } } else { state = .changed }
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { state = state == .possible ? .failed : .ended }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .cancelled }
        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    }
}

@available(iOS 26.0, *)
extension TabStrip: UIScrollViewDelegate, UITabBarDelegate, UIGestureRecognizerDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) { scrolled() }
    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        let pulledBack = wasPulled && item.tag == touched
        wasPulled = false
        if !pulledBack { onSelect?(item.tag) }
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}

/// Apple's private button views, grouped by parent, left to right
@MainActor
enum TabButtons {
    static func groups(in views: [UIView], except left: UIView? = nil) -> [(parent: UIView, buttons: [UIView])] {
        var groups: [(parent: UIView, buttons: [UIView])] = [], queue = views
        while !queue.isEmpty {
            let view = queue.removeFirst()
            if view === left { continue }
            if String(describing: type(of: view)).contains("TabButton"), let parent = view.superview {
                if let i = groups.firstIndex(where: { $0.parent === parent }) { groups[i].buttons.append(view) } else { groups.append((parent, [view])) }
                continue
            }
            queue.append(contentsOf: view.subviews)
        }
        return groups.map { ($0.parent, $0.buttons.sorted { $0.frame.midX < $1.frame.midX }) }
    }

    /// Lying down, the bar puts the icon beside the title
    static func isInline(_ button: UIView) -> Bool {
        guard let label = first(UILabel.self, in: button),
              let picture = first(UIImageView.self, in: button), picture.bounds.width > 1 else { return false }
        let heights = [label, picture].map { $0.convert($0.bounds, to: button).midY }
        return abs(heights[0] - heights[1]) < 6
    }

    static func first<T: UIView>(_ kind: T.Type, in view: UIView) -> T? {
        (view as? T) ?? view.subviews.lazy.compactMap { first(kind, in: $0) }.first
    }
}
#endif
