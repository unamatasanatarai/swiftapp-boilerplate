import Cocoa

public final class StatusBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var menu: NSMenu!

    /// Callback invoked when user selects "Open Window"
    public var onOpenWindow: (() -> Void)?

    /// Callback invoked when user selects "Quit"
    public var onQuitRequested: (() -> Void)?

    // Status bar icon loaded from Resources/AppIcon.png and scaled to 18x18 pt.
    private static let badgeIcon: NSImage = {
        let targetSize = NSSize(width: 18, height: 18)
        let sourceImage: NSImage? = {
            if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "png"),
               let img = NSImage(contentsOf: url) {
                return img
            }
            return NSImage(named: "AppIcon") ?? NSApp.applicationIconImage
        }()

        if let source = sourceImage, source.isValid {
            let resized = NSImage(size: targetSize, flipped: false) { rect in
                NSGraphicsContext.current?.imageInterpolation = .high
                source.draw(in: rect, from: .zero, operation: .copy, fraction: 1.0)
                return true
            }
            resized.isTemplate = false
            return resized
        }

        let fallback = NSImage(size: targetSize)
        fallback.isTemplate = true
        return fallback
    }()

    public override init() {
        super.init()
        setupStatusItem()
        setupMenu()
    }

    public var currentMenu: NSMenu {
        return menu
    }

    public var currentStatusItem: NSStatusItem? {
        return statusItem
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.toolTip = "\(AppConfig.appName) — Running"
            button.image = Self.badgeIcon
        }
        self.statusItem = item
    }

    public func updateIcon() {
        // Template image is automatically tinted by WindowServer; no dynamic redrawing needed.
        statusItem?.button?.image = Self.badgeIcon
    }

    public static func renderBadgeIcon(isDark: Bool) -> NSImage {
        // Maintained for backward compatibility
        return badgeIcon
    }

    public func setupMenu() {
        menu = NSMenu()

        let appItem = NSMenuItem(
            title: "\(AppConfig.appName) v\(AppConfig.version)",
            action: nil,
            keyEquivalent: ""
        )
        appItem.isEnabled = false
        menu.addItem(appItem)

        menu.addItem(NSMenuItem.separator())

        if onOpenWindow != nil {
            let openWindowItem = NSMenuItem(
                title: "Open Window",
                action: #selector(openWindowAction),
                keyEquivalent: "o"
            )
            openWindowItem.target = self
            menu.addItem(openWindowItem)
            menu.addItem(NSMenuItem.separator())
        }

        let quitItem = NSMenuItem(
            title: "Quit \(AppConfig.appName)",
            action: #selector(quitAction),
            keyEquivalent: "q"
        )
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    public func refreshMenu() {
        setupMenu()
    }

    public func cleanup() {
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    @objc private func openWindowAction() {
        onOpenWindow?()
    }

    @objc private func quitAction() {
        if let onQuit = onQuitRequested {
            onQuit()
        } else {
            cleanup()
            NSApp.terminate(nil)
            exit(0)
        }
    }
}
