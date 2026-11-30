import Cocoa
import os

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let logger = Logger(subsystem: AppConfig.bundleIdentifier, category: "Application")

    private var statusBarController: StatusBarController?

    // Lazy window initialization: backing store and view hierarchy are allocated only on demand,
    // saving ~16MB of resident memory during routine background/status bar operation.
    private var mainWindow: NSWindow?

    // MARK: - Double Cmd+Q to Exit
    private var lastQuitRequestTime: TimeInterval = 0
    private let doubleQuitThreshold: TimeInterval = 2.0
    private var quitNoticeWindow: NSPanel?
    private var quitNoticeTimer: Timer?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        setupMainMenu()

        let sbController = StatusBarController()
        sbController.onOpenWindow = { [weak self] in
            self?.showWindow()
        }
        sbController.onQuitRequested = { [weak self] in
            self?.handleQuitRequested(nil)
        }
        sbController.refreshMenu()
        self.statusBarController = sbController

        showWindow()

        Self.logger.info("\(AppConfig.appName, privacy: .public) started successfully.")
    }

    public func showWindow() {
        let win = getOrCreateWindow()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func getOrCreateWindow() -> NSWindow {
        if let win = mainWindow { return win }
        let win = createWindow()
        mainWindow = win
        return win
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // Application Menu
        let appMenuItem = NSMenuItem(title: AppConfig.appName, action: nil, keyEquivalent: "")
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu(title: AppConfig.appName)
        let aboutItem = NSMenuItem(title: "About \(AppConfig.appName)", action: #selector(showAboutPanel(_:)), keyEquivalent: "")
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        appMenu.addItem(NSMenuItem.separator())

        let hideItem = NSMenuItem(title: "Hide \(AppConfig.appName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(hideItem)

        let hideOthersItem = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthersItem)

        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit \(AppConfig.appName)", action: #selector(handleQuitRequested(_:)), keyEquivalent: "q")
        quitItem.target = self
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu

        // Window Menu
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)

        let windowMenu = NSMenu(title: "Window")
        let openWindowItem = NSMenuItem(title: "Open Window", action: #selector(openWindowFromMenu), keyEquivalent: "o")
        openWindowItem.target = self
        windowMenu.addItem(openWindowItem)
        windowMenu.addItem(NSMenuItem.separator())

        let closeItem = NSMenuItem(title: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(closeItem)
        let minimizeItem = NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(minimizeItem)
        windowMenuItem.submenu = windowMenu

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    @objc private func openWindowFromMenu() {
        showWindow()
    }

    static func aboutCreditsAttributedString(urlString: String = AppConfig.repositoryURL) -> NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let credits = NSMutableAttributedString(
            string: urlString,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .paragraphStyle: paragraphStyle
            ]
        )
        if let url = URL(string: urlString) {
            credits.addAttribute(.link, value: url, range: NSRange(location: 0, length: credits.length))
        }
        return credits
    }

    @objc private func showAboutPanel(_ sender: Any?) {
        NSApp.orderFrontStandardAboutPanel(options: [.credits: Self.aboutCreditsAttributedString()])
    }

    static func isQuitShortcut(modifiers: NSEvent.ModifierFlags, characters: String?, charactersIgnoringModifiers: String?) -> Bool {
        modifiers.contains(.command) && (charactersIgnoringModifiers == "q" || characters == "q")
    }

    static func shouldQuitImmediately(isKeyboardShortcut: Bool, now: TimeInterval, lastRequest: TimeInterval, threshold: TimeInterval) -> Bool {
        !isKeyboardShortcut || (now - lastRequest <= threshold)
    }

    static func centeredOrigin(size: NSSize, in rect: NSRect) -> NSPoint {
        NSPoint(x: round(rect.midX - size.width / 2), y: round(rect.midY - size.height / 2))
    }

    static func isQuitShortcut(event: NSEvent?) -> Bool {
        guard let event = event, event.type == .keyDown else { return false }
        return isQuitShortcut(modifiers: event.modifierFlags, characters: event.characters, charactersIgnoringModifiers: event.charactersIgnoringModifiers)
    }

    @objc public func handleQuitRequested(_ sender: Any?) {
        let now = ProcessInfo.processInfo.systemUptime
        if Self.shouldQuitImmediately(isKeyboardShortcut: Self.isQuitShortcut(event: NSApp.currentEvent), now: now, lastRequest: lastQuitRequestTime, threshold: doubleQuitThreshold) {
            terminateApplication()
        }
        lastQuitRequestTime = now
        showQuitNotice()
    }

    private func terminateApplication() -> Never {
        quitNoticeTimer?.invalidate()
        if let panel = quitNoticeWindow {
            hideQuitNotice(panel)
        }
        statusBarController?.cleanup()
        NSApp.terminate(nil)
        exit(0)
    }

    func hideQuitNotice(_ panel: NSPanel) {
        mainWindow?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    static func makeQuitNoticePanel() -> NSPanel {
        let size = NSSize(width: 210, height: 38)
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true

        let container = RoundedHUDView(frame: NSRect(origin: .zero, size: size))
        let label = NSTextField(labelWithString: "Press ⌘Q again to quit")
        label.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        panel.contentView = container
        return panel
    }

    /// Attaches the panel to the main window when visible, else to the screen; returns the rect to center in.
    func attachQuitNotice(_ panel: NSPanel) -> NSRect {
        if let appWin = mainWindow, appWin.isVisible {
            appWin.addChildWindow(panel, ordered: .above)
            return appWin.frame
        }
        panel.orderFrontRegardless()
        let screen = NSScreen.main ?? NSScreen.screens.first
        return screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
    }

    func fade(_ panel: NSPanel, to alpha: CGFloat, duration: TimeInterval, completion: (() -> Void)? = nil) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            panel.animator().alphaValue = alpha
        }, completionHandler: completion)
    }

    func showQuitNotice() {
        quitNoticeTimer?.invalidate()

        let panel = quitNoticeWindow ?? Self.makeQuitNoticePanel()
        quitNoticeWindow = panel

        let centerRect = attachQuitNotice(panel)
        panel.setFrameOrigin(Self.centeredOrigin(size: panel.frame.size, in: centerRect))

        panel.alphaValue = 0.0
        fade(panel, to: 1.0, duration: 0.15)

        quitNoticeTimer = Timer.scheduledTimer(withTimeInterval: doubleQuitThreshold, repeats: false) { [weak self] _ in
            self?.quitNoticeTimerFired()
        }
    }

    func quitNoticeTimerFired() {
        if let panel = quitNoticeWindow {
            dismissQuitNotice(panel)
        }
    }

    func dismissQuitNotice(_ panel: NSPanel) {
        fade(panel, to: 0.0, duration: 0.25) { [weak self] in
            self?.hideQuitNotice(panel)
            self?.lastQuitRequestTime = 0
        }
    }

    private static func makeLabel(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor? = nil) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = NSFont.systemFont(ofSize: size, weight: weight)
        if let color = color { label.textColor = color }
        label.alignment = .center
        return label
    }

    private static func makeIconView() -> NSImageView? {
        guard let image = NSImage(named: "AppIcon") ?? NSApp.applicationIconImage else { return nil }
        let view = NSImageView(image: image)
        view.imageScaling = .scaleProportionallyUpOrDown
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: 80).isActive = true
        view.heightAnchor.constraint(equalToConstant: 80).isActive = true
        return view
    }

    func createWindow() -> NSWindow {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 340),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.center()
        win.title = AppConfig.appName
        win.isReleasedWhenClosed = false

        let container = NSStackView()
        container.orientation = .vertical
        container.alignment = .centerX
        container.distribution = .gravityAreas
        container.spacing = 14
        container.edgeInsets = NSEdgeInsets(top: 36, left: 32, bottom: 36, right: 32)

        if let iconView = Self.makeIconView() {
            container.addArrangedSubview(iconView)
        }
        container.addArrangedSubview(Self.makeLabel(AppConfig.appName, size: 22, weight: .bold))
        container.addArrangedSubview(Self.makeLabel("Version \(AppConfig.version) (Build \(AppConfig.buildNumber))", size: 13, weight: .regular, color: .secondaryLabelColor))
        container.addArrangedSubview(Self.makeLabel("Your macOS application is running.", size: 13, weight: .medium, color: .labelColor))

        let quitButton = NSButton(title: "Quit \(AppConfig.appName)", target: self, action: #selector(handleQuitRequested(_:)))
        quitButton.bezelStyle = .rounded
        container.addArrangedSubview(quitButton)

        win.contentView = container
        return win
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    public func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        return .terminateNow
    }

    public func applicationWillTerminate(_ notification: Notification) {
        statusBarController?.cleanup()
        exit(0)
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}

// MARK: - Rounded Pill HUD View
private final class RoundedHUDView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let pillRect = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: pillRect, xRadius: pillRect.height / 2, yRadius: pillRect.height / 2)
        NSColor(white: 0.12, alpha: 0.94).setFill()
        path.fill()

        NSColor(white: 1.0, alpha: 0.18).setStroke()
        path.lineWidth = 1.0
        path.stroke()
    }
}
