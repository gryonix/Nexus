#if os(macOS)
import AppKit
import SwiftUI

/// The page under the title bar
@MainActor @Observable
final class MacPagePlace {
    fileprivate(set) var page: ClosedRange<CGFloat>?
    private(set) var putAway = 0

    fileprivate func wasPutAway(width: CGFloat, title: String) {
        if width > room(besideTitle: title) + 1 { putAway += 1 }
    }

    func room(besideTitle title: String) -> CGFloat {
        guard let page else { return .infinity }
        let title = (title as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 15, weight: .bold)]).width
        let start = max(page.lowerBound, 150)
        return max(150, page.upperBound - start - ceil(title) - 180)
    }
}

extension View {
    func macPagePlace(_ place: MacPagePlace) -> some View {
        onGeometryChange(for: ClosedRange<CGFloat>.self) {
            let frame = $0.frame(in: .global)
            return frame.minX...max(frame.minX, frame.maxX)
        } action: { if place.page != $0 { place.page = $0 } }
    }
}

@available(macOS 26.0, *)
struct MacSectionBar: View {
    let buttons: [MacStrip.Button]
    /// The window's title, with `place`: only in the title bar
    var title = ""
    var place: MacPagePlace?
    /// What stands beside it in the title bar
    var beside: CGFloat = 0
    @Binding var chosen: Int
    @State private var natural: CGFloat = 440

    var body: some View {
        Strip(buttons: buttons, chosen: $chosen, natural: $natural) { place?.wasPutAway(width: $0 + beside, title: title) }
            .frame(height: 36)
            .glassEffect(.regular, in: .capsule)
            .frame(minWidth: 0, idealWidth: natural, maxWidth: min(natural, room))
            .frame(width: place == nil ? nil : min(natural, room))
    }

    private var room: CGFloat { place.map { max(110, $0.room(besideTitle: title) - beside) } ?? .infinity }

    private struct Strip: NSViewRepresentable {
        let buttons: [MacStrip.Button]
        @Binding var chosen: Int
        @Binding var natural: CGFloat
        let putAway: (CGFloat) -> Void

        func makeNSView(context: Context) -> MacStrip { MacStrip() }

        func updateNSView(_ strip: MacStrip, context: Context) {
            strip.onSelect = { chosen = $0 }
            strip.onPutAway = putAway
            strip.fill(buttons)
            strip.choose(chosen)
            let width = strip.naturalWidth
            if width != natural { DispatchQueue.main.async { natural = width } }
        }
    }
}

@available(macOS 26.0, *)
final class MacStrip: NSScrollView {
    var onSelect: ((Int) -> Void)?
    var onPutAway: ((CGFloat) -> Void)?
    let control = Switch()
    private let row = Row()

    override init(frame: NSRect) {
        super.init(frame: frame)
        drawsBackground = false
        hasHorizontalScroller = false
        hasVerticalScroller = false
        verticalScrollElasticity = .none
        horizontalScrollElasticity = .allowed
        automaticallyAdjustsContentInsets = false
        contentView.drawsBackground = false
        wantsLayer = true
        layer?.masksToBounds = true
        control.trackingMode = .selectOne
        control.controlSize = .extraLarge
        control.borderShape = .capsule
        control.target = self
        control.action = #selector(picked)
        control.strip = self
        row.control = control
        row.addSubview(control)
        documentView = row
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not from a nib") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window == nil else { return }
        stopGliding()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self, self.window == nil else { return }
            self.onPutAway?(self.bounds.width)
        }
    }

    struct Button: Equatable {
        let title: String
        let iconName: String
        let labels: SectionLabels

        /// The picture a segment shows
        @MainActor var image: NSImage? {
            guard labels.showsIcon, let icon = NSImage(systemSymbolName: iconName, accessibilityDescription: title)?
                .withSymbolConfiguration(.init(pointSize: labels == .below ? 12 : 14, weight: .regular)) ?? named else { return nil }
            guard labels == .below else { return icon }
            let text = NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 9, weight: .medium)])
            let wide = text.size(), size = NSSize(width: ceil(max(wide.width, icon.size.width)), height: 28)
            let both = NSImage(size: size, flipped: false) { _ in
                let height = min(icon.size.height, 16), width = icon.size.width * height / max(1, icon.size.height)
                icon.draw(in: NSRect(x: (size.width - width) / 2, y: 12 + (16 - height) / 2, width: width, height: height))
                text.draw(at: NSPoint(x: (size.width - wide.width) / 2, y: 0))
                return true
            }
            both.isTemplate = true
            both.accessibilityDescription = title
            return both
        }

        @MainActor private var named: NSImage? {
            guard let image = NSImage(named: iconName)?.copy() as? NSImage else { return nil }
            image.size = NSSize(width: 16 * image.size.width / max(1, image.size.height), height: 16)
            image.isTemplate = true
            image.accessibilityDescription = title
            return image
        }
    }

    private var buttons: [Button] = []
    private var needs: [CGFloat] = []
    /// As wide as all the buttons need
    private(set) var naturalWidth: CGFloat = 0

    func fill(_ buttons: [Button]) {
        guard buttons != self.buttons else { return }
        self.buttons = buttons
        control.segmentCount = buttons.count
        let font = control.font ?? .systemFont(ofSize: 13)
        needs = buttons.enumerated().map { i, button in
            let image = button.image, title = button.labels == .text || button.labels == .beside ? button.title : ""
            control.setImage(image, forSegment: i)
            control.setLabel(title, forSegment: i)
            control.setToolTip(title.isEmpty ? button.title : nil, forSegment: i)
            let text = title.isEmpty ? 0 : ceil((title as NSString).size(withAttributes: [.font: font]).width)
            let width = text + (image?.size.width ?? 0) + (image != nil && !title.isEmpty ? 6 : 0) + 20
            control.setWidth(width, forSegment: i)
            return width
        }
        control.sizeToFit()
        naturalWidth = ceil(control.frame.width)
        laidOut = nil
        needsLayout = true
    }

    func choose(_ i: Int?) {
        guard control.selectedSegment != i ?? -1 else { return }
        control.selectedSegment = i ?? -1
        if let i { reveal(i, animated: window != nil) }
    }

    @objc fileprivate func picked() {
        let i = control.selectedSegment
        guard i >= 0 else { return }
        reveal(i, animated: true)
        onSelect?(i)
    }

    // MARK: Layout

    private var laidOut: NSSize?

    override func layout() {
        super.layout()
        layer?.cornerRadius = bounds.height / 2
        guard bounds.width > 0, laidOut != bounds.size else { return }
        laidOut = bounds.size
        let fits = naturalWidth <= bounds.width + 1
        row.frame = NSRect(x: 0, y: 0, width: fits ? bounds.width : naturalWidth, height: bounds.height)
        control.frame = NSRect(x: 0, y: (bounds.height - control.frame.height) / 2, width: row.frame.width, height: control.frame.height)
        horizontalScrollElasticity = fits ? .none : .allowed
        if control.selectedSegment >= 0 { reveal(control.selectedSegment, animated: false) }
    }

    // MARK: Scrolling

    private var most: CGFloat { max(0, row.frame.width - bounds.width) }

    /// How far the strip has been moved
    private var moved: CGFloat { contentView.bounds.minX - control.frame.minX }

    private func scroll(to x: CGFloat) {
        let inside = min(max(0, x), most)
        contentView.setBoundsOrigin(NSPoint(x: inside, y: 0))
        reflectScrolledClipView(contentView)
        control.setFrameOrigin(NSPoint(x: inside - x, y: control.frame.minY))
    }

    fileprivate func reveal(_ i: Int, animated: Bool) {
        guard most > 0.5 else { return }
        let more: CGFloat = 34, place = names(of: i), left = place.lowerBound, right = place.upperBound
        var x = moved
        if left - more < x { x = left - more }
        if right + more > x + bounds.width { x = right + more - bounds.width }
        x = min(max(0, x), most)
        guard abs(x - moved) > 0.5 else { return }
        stopGliding()
        guard animated, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return scroll(to: x) }
        control.setFrameOrigin(NSPoint(x: 0, y: control.frame.minY))
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.4
            c.timingFunction = CAMediaTimingFunction(controlPoints: 0.3, 0.2, 0.1, 1)
            contentView.animator().setBoundsOrigin(NSPoint(x: x, y: 0))
        }
    }

    override func scrollWheel(with event: NSEvent) {
        guard most > 0.5 else { return }
        stopGliding()
        guard !event.hasPreciseScrollingDeltas, event.scrollingDeltaX == 0, event.scrollingDeltaY != 0 else { return super.scrollWheel(with: event) }
        let x = min(max(0, contentView.bounds.minX - event.scrollingDeltaY * 24), most)
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.18
            contentView.animator().setBoundsOrigin(NSPoint(x: x, y: 0))
        }
    }

    // MARK: The mouse, as the finger on the iPhone's strip

    /// Where the names stand in the control.
    private func names(of i: Int) -> ClosedRange<CGFloat> {
        let all = (0..<control.segmentCount).map { control.width(forSegment: $0) }, sum = max(1, all.reduce(0, +))
        let k = control.bounds.width / sum, left = all.prefix(i).reduce(0, +) * k
        return left...(left + all[i] * k)
    }

    /// Whether the press took the glass itself
    fileprivate func isOnGlass(_ event: NSEvent) -> Bool {
        let i = control.selectedSegment
        return i >= 0 && names(of: i).contains(control.convert(event.locationInWindow, from: nil).x)
    }

    fileprivate var scrolls: Bool { most > 0.5 }

    fileprivate func drag(from down: NSEvent) -> Bool {
        stopGliding()
        let from = moved, start = down.locationInWindow.x
        var moving = false, trail: [(t: TimeInterval, x: CGFloat)] = []
        while let e = window?.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            let x = e.locationInWindow.x
            if e.type == .leftMouseUp {
                guard moving else { NSApp.postEvent(e, atStart: true); return false }
                let last = trail.last { e.timestamp - $0.t > 0.03 } ?? trail.first
                let fresh = trail.last.map { e.timestamp - $0.t < 0.08 } ?? false
                let pace = last.map { fresh && e.timestamp > $0.t ? -(x - $0.x) / CGFloat(e.timestamp - $0.t) : 0 } ?? 0
                glide(at: pace)
                return true
            }
            if !moving, abs(x - start) > 3 { moving = true }
            guard moving else { continue }
            trail = trail.suffix(12) + [(e.timestamp, x)]
            scroll(to: pulled(from - (x - start)))
        }
        return moving
    }

    /// Beyond its end the strip follows less and less.
    private func pulled(_ x: CGFloat) -> CGFloat {
        func less(_ over: CGFloat) -> CGFloat { (1 - 1 / (over * 0.55 / bounds.width + 1)) * bounds.width }
        return x < 0 ? -less(-x) : x > most ? most + less(x - most) : x
    }

    private var gliding: CADisplayLink?, pace: CGFloat = 0, pull: (() -> CGFloat?)?

    fileprivate func stopGliding() { gliding?.invalidate(); gliding = nil; pull = nil }

    private func start() {
        gliding?.invalidate()
        gliding = displayLink(target: self, selector: #selector(step))
        gliding?.add(to: .main, forMode: .common)
    }

    private func glide(at pace: CGFloat) {
        self.pace = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : pace
        start()
    }

    fileprivate func followGlass(from down: NSEvent) {
        stopGliding()
        let held = convert(down.locationInWindow, from: nil).x, offset = moved, edge: CGFloat = 30
        pull = { [weak self] in
            guard let self, let window else { return nil }
            let x = convert(window.mouseLocationOutsideOfEventStream, from: nil).x
            guard abs(x - held) > 3 else { return nil }
            let way = x > held ? max(edge, bounds.width - edge - held) : max(edge, held - edge)
            return offset + ((x > held ? most : 0) - offset) * min(1, abs(x - held) / way)
        }
        start()
    }

    @objc private func step(_ link: CADisplayLink) {
        guard window != nil else { return stopGliding() }
        let dt = CGFloat(min(0.05, max(0.001, link.targetTimestamp - link.timestamp))), x = moved
        if let pull {
            guard let goal = pull(), abs(goal - x) > 0.1 else { return }
            return scroll(to: x + (goal - x) * (1 - exp(-dt / 0.03)))
        }
        let end = min(max(0, x), most)
        if abs(end - x) > 0.3 {
            let k: CGFloat = 14
            pace += (-k * k * (x - end) - 2 * k * pace) * dt
        } else if abs(pace) < 8 {
            scroll(to: end)
            return stopGliding()
        } else { pace *= exp(-dt / 0.42) }
        scroll(to: x + pace * dt)
    }

    private final class Row: NSView {
        weak var control: Switch?
        override var mouseDownCanMoveWindow: Bool { false }
        override func mouseDown(with event: NSEvent) { control?.mouseDown(with: event) }
    }

    final class Switch: NSSegmentedControl {
        fileprivate weak var strip: MacStrip?
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func mouseDown(with event: NSEvent) {
            guard let strip, strip.scrolls else { return super.mouseDown(with: event) }
            if strip.isOnGlass(event) {
                strip.followGlass(from: event)
                super.mouseDown(with: event)
                strip.stopGliding()
                if selectedSegment >= 0 { strip.reveal(selectedSegment, animated: true) }
            } else if !strip.drag(from: event) {
                super.mouseDown(with: event)
            }
        }
    }
}
#endif
