import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var menuBarHostingController: NSHostingController<MenuBarView>?
    private var arrivalsWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var arrivalsWindowDelegate: WindowCloseDelegate?
    private var settingsWindowDelegate: WindowCloseDelegate?

    // MARK: - App launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        requestNotificationPermission()
        setupStatusItem()
        MonitorService.shared.start()
    }

    // MARK: - Notification permission

    private func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification auth error: \(error)")
            }
        }
    }

    // Deliver notifications even if app is in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                 willPresent notification: UNNotification,
                                 withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // MARK: - Status item / menu bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "bus.fill", accessibilityDescription: "Next Bus")
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover = NSPopover()
        popover.contentSize = NSSize(width: 280, height: 300)
        popover.behavior = .transient

        let hc = NSHostingController(rootView: makeMenuBarView())
        menuBarHostingController = hc
        popover.contentViewController = hc
    }

    private func makeMenuBarView() -> MenuBarView {
        MenuBarView(
            onShowArrivals: { [weak self] in
                self?.closePopover()
                self?.showArrivalsWindow()
            },
            onShowSettings: { [weak self] in
                self?.closePopover()
                self?.showSettingsWindow()
            },
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )
    }

    @objc private func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            openPopover()
        }
    }

    private func openPopover() {
        guard let button = statusItem.button else { return }
        // Create a fresh hosting controller each time so SwiftUI builds a new
        // view tree — reassigning rootView reuses cached state and shows stale times.
        let hc = NSHostingController(rootView: makeMenuBarView())
        menuBarHostingController = hc
        popover.contentViewController = hc
        Task { await MonitorService.shared.poll() }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    // MARK: - Arrivals window

    func showArrivalsWindow() {
        if let existing = arrivalsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Next Bus — Arrivals"
        window.center()
        window.contentViewController = NSHostingController(rootView: ArrivalsView())
        window.isReleasedWhenClosed = false
        let arrivalsDelegate = WindowCloseDelegate { [weak self] in
            self?.arrivalsWindow = nil
            self?.arrivalsWindowDelegate = nil
        }
        arrivalsWindowDelegate = arrivalsDelegate
        window.delegate = arrivalsDelegate
        arrivalsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Settings window

    func showSettingsWindow() {
        if let existing = settingsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Next Bus — Settings"
        let hostingController = NSHostingController(rootView: SettingsView())
        hostingController.view.frame = NSRect(x: 0, y: 0, width: 360, height: 500)
        window.contentViewController = hostingController
        window.setContentSize(NSSize(width: 360, height: 500))
        window.center()
        window.isReleasedWhenClosed = false
        let settingsDelegate = WindowCloseDelegate { [weak self] in
            self?.settingsWindow = nil
            self?.settingsWindowDelegate = nil
        }
        settingsWindowDelegate = settingsDelegate
        window.delegate = settingsDelegate
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Window close delegate helper

private final class WindowCloseDelegate: NSObject, NSWindowDelegate {
    private let onClose: () -> Void
    init(onClose: @escaping () -> Void) { self.onClose = onClose }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }
}
