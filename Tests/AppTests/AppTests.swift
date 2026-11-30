import Cocoa

public enum AppTests {
    public static func run(testRunner: (String, () throws -> Void) -> Void) {
        testRunner("AppConfig returns valid non-empty application name") {
            assert(!AppConfig.appName.isEmpty, "App name should not be empty")
        }

        testRunner("AppConfig returns valid bundle identifier") {
            assert(!AppConfig.bundleIdentifier.isEmpty, "Bundle identifier should not be empty")
            assert(AppConfig.bundleIdentifier.contains("."), "Bundle identifier should be reverse-DNS style")
        }

        testRunner("AppConfig provides version string") {
            assert(!AppConfig.version.isEmpty, "Version should not be empty")
        }

        testRunner("AppConfig provides build number") {
            assert(!AppConfig.buildNumber.isEmpty, "Build number should not be empty")
        }

        testRunner("StatusBarController initializes menu correctly") {
            let controller = StatusBarController()
            assert(controller.currentMenu.items.count >= 2, "Menu should have items")
            assert(controller.currentMenu.items.contains { $0.title.contains("Quit") }, "Menu should contain quit item")
        }

        testRunner("AppConfig.firstNonEmpty skips nil and empty values") {
            assert(AppConfig.firstNonEmpty([nil, "", "a", "b"]) == "a")
            assert(AppConfig.firstNonEmpty([nil, ""]) == nil)
        }

        testRunner("AppConfig.trimmedContents handles missing resources") {
            assert(AppConfig.trimmedContents(ofResource: "DOES_NOT_EXIST_\(UUID().uuidString)") == nil)
        }

        testRunner("AppConfig.trimmedContents trims file contents") {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: dir) }
            try "  1.2.3\n".write(to: dir.appendingPathComponent("VERSION"), atomically: true, encoding: .utf8)
            let bundle = Bundle(path: dir.path)
            assert(bundle != nil, "temp dir should load as a bundle")
            assert(AppConfig.trimmedContents(ofResource: "VERSION", in: bundle!) == "1.2.3")
        }

        testRunner("Quit shortcut detection") {
            assert(AppDelegate.isQuitShortcut(modifiers: .command, characters: "q", charactersIgnoringModifiers: "q"))
            assert(AppDelegate.isQuitShortcut(modifiers: .command, characters: "q", charactersIgnoringModifiers: nil))
            assert(AppDelegate.isQuitShortcut(modifiers: .command, characters: nil, charactersIgnoringModifiers: "q"))
            assert(!AppDelegate.isQuitShortcut(modifiers: [], characters: "q", charactersIgnoringModifiers: "q"))
            assert(!AppDelegate.isQuitShortcut(modifiers: .command, characters: "w", charactersIgnoringModifiers: "w"))
        }

        testRunner("Double-quit decision") {
            assert(AppDelegate.shouldQuitImmediately(isKeyboardShortcut: false, now: 100, lastRequest: 0, threshold: 2))
            assert(AppDelegate.shouldQuitImmediately(isKeyboardShortcut: true, now: 11, lastRequest: 10, threshold: 2))
            assert(!AppDelegate.shouldQuitImmediately(isKeyboardShortcut: true, now: 100, lastRequest: 10, threshold: 2))
        }

        testRunner("Quit notice is centered in a rect") {
            let origin = AppDelegate.centeredOrigin(size: NSSize(width: 100, height: 40), in: NSRect(x: 0, y: 0, width: 400, height: 200))
            assert(origin == NSPoint(x: 150, y: 80))
        }

        testRunner("Quit notice panel is a floating click-through HUD") {
            let panel = AppDelegate.makeQuitNoticePanel()
            assert(panel.level == .floating)
            assert(panel.ignoresMouseEvents)
            assert(panel.contentView?.subviews.count == 1)
        }

        testRunner("Main window shows title, version and quit button") {
            let win = AppDelegate().createWindow()
            assert(win.title == AppConfig.appName)
            assert(!win.isReleasedWhenClosed, "Main window must not be released when closed so it can be reopened from the Dock")
            let stack = win.contentView as? NSStackView
            assert(stack != nil && stack!.arrangedSubviews.contains { $0 is NSButton })
        }

        testRunner("Closing main window and reopening from Dock keeps window alive") {
            let delegate = AppDelegate()
            delegate.showWindow()
            let reopenResult = delegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: false)
            assert(reopenResult)
            NSApp.windows.forEach { $0.close() }
            assert(delegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: false))
            NSApp.windows.forEach { $0.close() }
        }

        testRunner("Quit shortcut detection from events") {
            assert(!AppDelegate.isQuitShortcut(event: nil))
            func key(_ type: NSEvent.EventType, _ flags: NSEvent.ModifierFlags) -> NSEvent? {
                NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
                                 context: nil, characters: "q", charactersIgnoringModifiers: "q", isARepeat: false, keyCode: 12)
            }
            assert(AppDelegate.isQuitShortcut(event: key(.keyDown, .command)))
            assert(!AppDelegate.isQuitShortcut(event: key(.keyUp, .command)))
            assert(!AppDelegate.isQuitShortcut(event: key(.keyDown, [])))
        }

        testRunner("Quit notice attaches to screen without a main window") {
            let delegate = AppDelegate()
            let panel = AppDelegate.makeQuitNoticePanel()
            let rect = delegate.attachQuitNotice(panel)
            assert(rect.width > 0 && rect.height > 0)
            delegate.hideQuitNotice(panel)
        }

        testRunner("Quit notice shows, reuses its panel, and dismisses") {
            let delegate = AppDelegate()
            delegate.quitNoticeTimerFired()
            delegate.showQuitNotice()
            delegate.showQuitNotice()
            delegate.quitNoticeTimerFired()
            let panel = AppDelegate.makeQuitNoticePanel()
            delegate.dismissQuitNotice(panel)
            delegate.hideQuitNotice(panel)
        }
        testRunner("About credits include clickable repository URL") {
            let credits = AppDelegate.aboutCreditsAttributedString()
            assert(credits.string == AppConfig.repositoryURL)
            let link = credits.attribute(.link, at: 0, effectiveRange: nil) as? URL
            assert(link?.absoluteString == AppConfig.repositoryURL)
        }
    }
}
