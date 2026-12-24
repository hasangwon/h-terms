//
//  LauncherBar.swift
//  iTerm2SharedARC
//
//  A strip under a vertical tab bar with a button that opens a terminal and one
//  that opens the launcher's menu. It is a sibling of the tab bar, not part of
//  it, so it stays put however far the tabs scroll and the tab bar's own code
//  doesn't know about it.
//

import AppKit

@objc(iTermLauncherBar)
final class LauncherBar: NSView {
    private static let height: CGFloat = 34
    private static let margin: CGFloat = 8
    private static let menuButtonWidth: CGFloat = 26
    /// Narrower than this there is only room for the plus sign.
    private static let minimumWidthForTitle: CGFloat = 120

    private let newButton = LauncherBarButton()
    private let menuButton = LauncherBarButton()
    private let separator = NSBox()
    // Draws the background, so that it matches the tab bar in every theme.
    private weak var tabBar: PSMTabBarControl?
    private weak var drawnStyle: PSMTabStyle?
    // Kept until the next one opens: a picked item's action needs its menu alive.
    private var openMenu: NSMenu?
    private lazy var menuBuilder = LauncherMenu(window: { [weak self] in
        self?.window?.windowController as? PseudoTerminal
    })

    /// Shows the bar at the bottom of the tab bar's backing if the tab bar is
    /// vertical, and returns the part of the backing left for the tab bar.
    @objc(layOutInBacking:tabBar:)
    static func layOut(in backing: NSView, tabBar: PSMTabBarControl) -> NSRect {
        let bounds = backing.bounds
        let existing = backing.subviews.lazy.compactMap { $0 as? LauncherBar }.first
        guard tabBar.orientation == .verticalOrientation, bounds.height > height * 4 else {
            existing?.isHidden = true
            return bounds
        }
        let bar = existing ?? LauncherBar(frame: NSRect(x: 0, y: 0, width: bounds.width, height: height))
        if existing == nil {
            backing.addSubview(bar)
        }
        bar.isHidden = false
        bar.tabBar = tabBar
        if bar.drawnStyle !== tabBar.style {
            bar.needsDisplay = true
        }
        bar.appearance = tabBar.style.accessoryAppearance
        bar.frame = NSRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: height)
        return NSRect(x: bounds.minX, y: bounds.minY + height, width: bounds.width, height: bounds.height - height)
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        autoresizingMask = [.width, .maxYMargin]

        separator.boxType = .separator
        addSubview(separator)

        newButton.configure(symbolName: "plus", toolTip: LauncherStrings.newTerminalToolTip)
        newButton.target = self
        newButton.action = #selector(newTerminal(_:))
        addSubview(newButton)

        menuButton.configure(symbolName: "chevron.down", toolTip: LauncherStrings.menuToolTip)
        menuButton.target = self
        menuButton.action = #selector(showMenu(_:))
        // As a menu button does, so press, drag, and release picks an item.
        menuButton.sendAction(on: [.leftMouseDown])
        addSubview(menuButton)
        layOutSubviews()
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        // What the tab bar's background can depend on besides its layout.
        let center = NotificationCenter.default
        center.removeObserver(self)
        guard let newWindow else {
            return
        }
        for name in [NSWindow.didBecomeKeyNotification,
                     NSWindow.didResignKeyNotification,
                     NSWindow.didBecomeMainNotification,
                     NSWindow.didResignMainNotification] {
            center.addObserver(self, selector: #selector(redraw(_:)), name: name, object: newWindow)
        }
        center.addObserver(self,
                           selector: #selector(selectedTabDidChange(_:)),
                           name: NSNotification.Name(iTermSelectedTabDidChange),
                           object: nil)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    @objc private func redraw(_ notification: Notification) {
        needsDisplay = true
    }

    @objc private func selectedTabDidChange(_ notification: Notification) {
        // Drawing the background takes longer the more tabs there are, so don't
        // do it on every tab switch. Only Minimal takes its color from the tab.
        if tabBar?.style is PSMMinimalTabStyle {
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let tabBar else {
            return
        }
        drawnStyle = tabBar.style
        // An empty clip rect means only the background, not the tabs. The tab bar
        // draws the margins around its tabs the same way.
        NSGraphicsContext.saveGraphicsState()
        bounds.clip()
        tabBar.style.drawTabBar(tabBar, in: tabBar.bounds, clipRect: .zero, horizontal: false, withOverflow: false)
        NSGraphicsContext.restoreGraphicsState()
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        layOutSubviews()
    }

    private func layOutSubviews() {
        let content = bounds.insetBy(dx: Self.margin, dy: 4)
        separator.frame = NSRect(x: bounds.minX, y: bounds.maxY - 1, width: bounds.width, height: 1)
        let menuWidth = min(Self.menuButtonWidth, max(0, content.width / 2))
        menuButton.frame = NSRect(x: content.maxX - menuWidth, y: content.minY, width: menuWidth, height: content.height)
        newButton.frame = NSRect(x: content.minX, y: content.minY, width: max(0, content.width - menuWidth), height: content.height)
        newButton.label = bounds.width >= Self.minimumWidthForTitle ? LauncherStrings.newTerminal : ""
    }

    @objc private func newTerminal(_ sender: Any?) {
        guard let terminal = window?.windowController as? PseudoTerminal else {
            return
        }
        Launcher.openTerminal(in: terminal)
    }

    @objc private func showMenu(_ sender: NSButton) {
        let menu = NSMenu()
        menuBuilder.populate(menu)
        openMenu = menu
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.maxY + 4), in: sender)
    }

    // The bar covers the backing, so a click between the buttons must not fall
    // through to whatever is underneath.
    override func mouseDown(with event: NSEvent) {}
}

/// A borderless button that shows a highlight under the pointer.
private final class LauncherBarButton: NSButton {
    private var trackingArea: NSTrackingArea?
    private var isHovered = false {
        didSet {
            if isHovered != oldValue {
                needsDisplay = true
            }
        }
    }

    var label = "" {
        didSet {
            guard label != oldValue else {
                return
            }
            title = label
            imagePosition = label.isEmpty ? .imageOnly : .imageLeading
            alignment = label.isEmpty ? .center : .left
        }
    }

    func configure(symbolName: String, toolTip: String) {
        isBordered = false
        bezelStyle = .regularSquare
        title = ""
        imagePosition = .imageOnly
        imageHugsTitle = true
        font = .systemFont(ofSize: NSFont.systemFontSize(for: .small) + 1)
        contentTintColor = .secondaryLabelColor
        image = NSImage(systemSymbolName: symbolName, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 11, weight: .medium))
        self.toolTip = toolTip
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(rect: .zero,
                                  options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                  owner: self)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
    }

    override func draw(_ dirtyRect: NSRect) {
        if isHovered || isHighlighted {
            NSColor.labelColor.withAlphaComponent(isHighlighted ? 0.14 : 0.08).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        }
        super.draw(dirtyRect)
    }
}
