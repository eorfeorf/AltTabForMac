import AppKit
import SwitcherCore

private final class SwitcherPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class DismissView: NSView {
    var dismiss: (() -> Void)?
    override func mouseDown(with event: NSEvent) { dismiss?() }
    override func rightMouseDown(with event: NSEvent) { dismiss?() }
}

final class WindowTile: NSView {
    let record: WindowRecord
    var thumbnail: NSImage? { didSet { needsDisplay = true } }
    var selected = false { didSet { needsDisplay = true; setAccessibilityValue(selected ? "Selected" : "") } }
    var onActivate: (() -> Void)?
    var onClose: (() -> Void)?
    private var hovered = false
    private var tracking: NSTrackingArea?
    override var isFlipped: Bool { true }
    private var closeRect: NSRect { NSRect(x: bounds.width - 34, y: 6, width: 28, height: 28) }

    init(record: WindowRecord, frame: NSRect) {
        self.record = record
        super.init(frame: frame)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("\(record.appName), \(record.title)")
        setAccessibilityHelp(L("クリックして切り替えます", "Click to switch to this window"))
        toolTip = "\(record.appName) — \(record.title)"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovered = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hovered = false; needsDisplay = true }
    override func mouseDown(with event: NSEvent) {
        if closeRect.contains(convert(event.locationInWindow, from: nil)) { onClose?() }
        else { onActivate?() }
    }
    override func accessibilityPerformPress() -> Bool { onActivate?(); return true }

    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 7, yRadius: 7)
        (dark ? NSColor.white : NSColor.black).withAlphaComponent(selected ? 0.10 : hovered ? 0.07 : 0.035).setFill()
        shape.fill()
        if selected {
            NSColor(srgbRed: 0.36, green: 0.70, blue: 1, alpha: 1).setStroke()
            shape.lineWidth = 3
            shape.stroke()
        }
        record.icon?.draw(in: NSRect(x: 13, y: 13, width: 18, height: 18), from: .zero,
                          operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let font = NSFont(name: "Segoe UI", size: 12) ?? NSFont.systemFont(ofSize: 12)
        (record.title as NSString).draw(in: NSRect(x: 39, y: 13, width: bounds.width - 78, height: 18), withAttributes: [
            .font: font, .foregroundColor: NSColor.labelColor, .paragraphStyle: style
        ])
        if hovered || selected {
            let x = NSBezierPath()
            let center = NSPoint(x: closeRect.midX, y: closeRect.midY)
            x.move(to: NSPoint(x: center.x - 4, y: center.y - 4))
            x.line(to: NSPoint(x: center.x + 4, y: center.y + 4))
            x.move(to: NSPoint(x: center.x + 4, y: center.y - 4))
            x.line(to: NSPoint(x: center.x - 4, y: center.y + 4))
            NSColor.labelColor.withAlphaComponent(0.8).setStroke()
            x.lineWidth = 1.3
            x.stroke()
        }
        let preview = NSRect(x: 10, y: 40, width: bounds.width - 20, height: bounds.height - 50)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: preview, xRadius: 3, yRadius: 3).addClip()
        if let thumbnail {
            let ratio = min(preview.width / max(1, thumbnail.size.width), preview.height / max(1, thumbnail.size.height))
            let size = NSSize(width: thumbnail.size.width * ratio, height: thumbnail.size.height * ratio)
            let rect = NSRect(x: preview.midX - size.width / 2, y: preview.midY - size.height / 2, width: size.width, height: size.height)
            thumbnail.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
        } else {
            (dark ? NSColor.black : NSColor.white).withAlphaComponent(0.12).setFill()
            preview.fill()
            let iconSize: CGFloat = min(56, preview.height * 0.42)
            record.icon?.draw(in: NSRect(x: preview.midX - iconSize / 2, y: preview.midY - iconSize / 2 - 9, width: iconSize, height: iconSize),
                              from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            let note = record.isMinimized ? L("最小化", "Minimized") : record.isHidden ? L("非表示", "Hidden") : record.appName
            let centered = NSMutableParagraphStyle()
            centered.alignment = .center
            centered.lineBreakMode = .byTruncatingTail
            (note as NSString).draw(in: NSRect(x: preview.minX + 8, y: preview.midY + iconSize / 2, width: preview.width - 16, height: 19),
                                  withAttributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: centered])
        }
        NSGraphicsContext.restoreGraphicsState()
    }
}

@MainActor
final class SwitcherOverlay {
    private var panel: SwitcherPanel?
    private var dimmers: [NSPanel] = []
    private var scrollView: NSScrollView?
    private var tiles: [WindowTile] = []
    private(set) var columns = 1
    var onActivate: ((Int) -> Void)?
    var onClose: ((Int) -> Void)?
    var onCancel: (() -> Void)?

    var isVisible: Bool { panel?.isVisible == true }

    func show(windows: [WindowRecord], selected: Int, images: [String: NSImage], screen: NSScreen? = nil) {
        hide()
        guard !windows.isEmpty, let screen = screen ?? targetScreen() else { return }
        let layout = SwitcherLayout(count: windows.count, screenWidth: screen.visibleFrame.width, screenHeight: screen.visibleFrame.height)
        columns = layout.columns
        let frame = NSRect(x: screen.visibleFrame.midX - layout.width / 2, y: screen.visibleFrame.midY - layout.height / 2,
                           width: layout.width, height: layout.height)
        let panel = SwitcherPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        let theme = UserDefaults.standard.string(forKey: "theme") ?? "system"
        if theme != "system" { panel.appearance = NSAppearance(named: theme == "dark" ? .darkAqua : .aqua) }

        let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: frame.size))
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 11
        background.layer?.masksToBounds = true
        background.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        background.layer?.borderWidth = 1
        panel.contentView = background
        let scroll = NSScrollView(frame: background.bounds.insetBy(dx: 12, dy: 12))
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = layout.totalRows > layout.visibleRows
        scroll.scrollerStyle = .overlay
        scroll.autohidesScrollers = true
        scroll.horizontalScrollElasticity = .none
        scroll.verticalScrollElasticity = .none
        let contentHeight = Double(layout.totalRows) * (layout.tileHeight + 12) - 12 + 12
        let document = FlippedView(frame: NSRect(x: 0, y: 0, width: frame.width - 24, height: contentHeight))
        for (index, record) in windows.enumerated() {
            let row = index / columns
            let col = index % columns
            let rowCount = min(columns, windows.count - row * columns)
            let rowWidth = Double(rowCount) * layout.tileWidth + Double(rowCount - 1) * 12
            let originX = (document.bounds.width - rowWidth) / 2
            let tile = WindowTile(record: record, frame: NSRect(x: originX + Double(col) * (layout.tileWidth + 12),
                                  y: 6 + Double(row) * (layout.tileHeight + 12), width: layout.tileWidth, height: layout.tileHeight))
            tile.thumbnail = images[record.id]
            tile.onActivate = { [weak self] in self?.onActivate?(index) }
            tile.onClose = { [weak self] in self?.onClose?(index) }
            document.addSubview(tile)
            tiles.append(tile)
        }
        scroll.documentView = document
        background.addSubview(scroll)
        self.scrollView = scroll
        self.panel = panel
        for display in NSScreen.screens {
            let dimmer = SwitcherPanel(contentRect: display.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            dimmer.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue - 1)
            dimmer.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            dimmer.backgroundColor = NSColor.black.withAlphaComponent(0.18)
            dimmer.isOpaque = false
            dimmer.hasShadow = false
            dimmer.hidesOnDeactivate = false
            dimmer.isReleasedWhenClosed = false
            let dismiss = DismissView(frame: NSRect(origin: .zero, size: display.frame.size))
            dismiss.dismiss = { [weak self] in self?.onCancel?() }
            dimmer.contentView = dismiss
            dimmer.orderFrontRegardless()
            dimmers.append(dimmer)
        }
        panel.orderFrontRegardless()
        select(selected)
    }

    func select(_ index: Int) {
        for (i, tile) in tiles.enumerated() { tile.selected = i == index }
        if tiles.indices.contains(index) {
            tiles[index].scrollToVisible(tiles[index].bounds.insetBy(dx: -4, dy: -6))
            NSAccessibility.post(element: tiles[index], notification: .focusedUIElementChanged)
        }
    }

    func setImage(id: String, image: NSImage) { tiles.first { $0.record.id == id }?.thumbnail = image }

    func hide() {
        panel?.orderOut(nil)
        panel = nil
        dimmers.forEach { $0.orderOut(nil) }
        dimmers.removeAll()
        tiles.removeAll()
        scrollView = nil
    }

    private func targetScreen() -> NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
    }

    func writePreview(to path: String) throws {
        guard let view = panel?.contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        if let data = bitmap.representation(using: .png, properties: [:]) { try data.write(to: URL(fileURLWithPath: path)) }
    }
}
