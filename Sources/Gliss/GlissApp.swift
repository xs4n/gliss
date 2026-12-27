import SwiftUI
import AppKit
import Combine
import CoreText

@main
struct GlissMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerBundledFonts()
        setupMenuBar()
        observeMenuBarVisibility()
        observeAppearanceChanges()
        openSettingsWindow()

        if !AccessibilityHelper.isTrusted {
            AccessibilityHelper.requestPermissionPrompt()
        }
    }

    private func registerBundledFonts() {
        let fontNames = [
            "PlusJakartaSans-Regular",
            "PlusJakartaSans-Medium",
            "PlusJakartaSans-SemiBold",
            "PlusJakartaSans-Bold",
            "PlusJakartaSans-ExtraBold"
        ]
        for name in fontNames {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: name, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    private func observeAppearanceChanges() {
        AppState.shared.$config
            .map(\.general.appearanceMode)
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] mode in
                self?.settingsWindow?.appearance = NSAppearance(named: mode == .dark ? .darkAqua : .aqua)
            }
            .store(in: &cancellables)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettingsWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        EventTapManager.shared.stop()
        DeviceManager.shared.stopMonitoring()
        AppState.shared.saveConfigNow()
    }

    private func observeMenuBarVisibility() {
        AppState.shared.$config
            .map(\.general.showInMenuBar)
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] show in
                self?.statusItem?.isVisible = show
            }
            .store(in: &cancellables)
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let img = NSImage(systemSymbolName: "computermouse.fill", accessibilityDescription: "Gliss")
            img?.isTemplate = true
            button.image = img
        }

        let menu = NSMenu()
        let titleItem = NSMenuItem(title: "Gliss", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        let smoothToggle = NSMenuItem(title: "Toggle Trackpad Smooth Scroll", action: #selector(toggleSmoothScroll), keyEquivalent: "s")
        smoothToggle.target = self
        menu.addItem(smoothToggle)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "Gliss Settings...", action: #selector(openSettingsWindow), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let reloadItem = NSMenuItem(title: "Reload Config", action: #selector(reloadConfig), keyEquivalent: "r")
        reloadItem.target = self
        menu.addItem(reloadItem)

        let revealItem = NSMenuItem(title: "Reveal Config in Finder...", action: #selector(revealConfig), keyEquivalent: "")
        revealItem.target = self
        menu.addItem(revealItem)

        let supportItem = NSMenuItem(title: "Support Gliss on Saweria...", action: #selector(openSupport), keyEquivalent: "")
        supportItem.target = self
        menu.addItem(supportItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit Gliss", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        item.isVisible = AppState.shared.config.general.showInMenuBar
        self.statusItem = item
    }

    @objc func openSettingsWindow() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let rootView = MainSettingsView()
            .environmentObject(AppState.shared)

        let hosting = NSHostingController(rootView: rootView)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Gliss"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        let initialMode = AppState.shared.config.general.appearanceMode
        window.appearance = NSAppearance(named: initialMode == .dark ? .darkAqua : .aqua)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.minSize = NSSize(width: 820, height: 590)
        window.center()
        window.contentViewController = hosting
        window.isReleasedWhenClosed = false
        window.delegate = self

        self.settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func toggleSmoothScroll() {
        var scheme = AppState.shared.currentScheme
        scheme.scrolling.smooth.enabled.toggle()
        AppState.shared.currentScheme = scheme
    }

    @objc private func reloadConfig() {
        AppState.shared.loadConfig()
    }

    @objc private func revealConfig() {
        AppState.shared.revealConfigInFinder()
    }

    @objc private func openSupport() {
        if let url = URL(string: "https://saweria.co/evnexe") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
