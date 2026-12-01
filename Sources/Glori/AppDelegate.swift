import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let state = AppState()
    private let recorder = RapidTakeRecorder()
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var overlayCoordinator: OverlayCoordinator!
    private var hotKeyManager: HotKeyManager!
    private var outsideClickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        configurePopover()
        overlayCoordinator = OverlayCoordinator(state: state)
        hotKeyManager = HotKeyManager(state: state) { [weak self] in
            self?.toggleRecording()
        }
        recorder.onStateChange = { [weak self] in self?.updateStatusItemAppearance() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            startOutsideClickMonitor()
        }
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem.button else { return }
        button.image = NSImage(
            systemSymbolName: "rectangle.inset.filled.and.person.filled",
            accessibilityDescription: "Glori"
        )
        button.image?.isTemplate = true
        button.target = self
        button.action = #selector(togglePopover)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func configurePopover() {
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: MenuView(
                state: state,
                recorder: recorder,
                openSettings: { [weak self] in self?.openSettings() },
                chooseWallpaper: { [weak self] in self?.chooseWallpaper() },
                toggleRecording: { [weak self] in self?.toggleRecording() },
                quit: { NSApp.terminate(nil) }
            )
        )
    }

    private func openSettings() {
        popover.performClose(nil)

        if let settingsWindow {
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let controller = NSHostingController(rootView: SettingsView(state: state))
        let window = NSWindow(contentViewController: controller)
        window.title = "Glori Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("GloriSettings")
        window.makeKeyAndOrderFront(nil)
        settingsWindow = window
        NSApp.activate(ignoringOtherApps: true)
    }

    private func chooseWallpaper() {
        let panel = NSOpenPanel()
        panel.title = "Choose a Glori Wallpaper"
        panel.prompt = "Choose"
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.begin { [weak self] response in
            guard response == .OK else { return }
            self?.state.setWallpaper(url: panel.url)
        }
    }

    private func toggleRecording() {
        popover?.performClose(nil)
        if state.mode == .standard {
            state.mode = .focus
        }

        recorder.toggle()
    }

    private func updateStatusItemAppearance() {
        guard let button = statusItem.button else { return }
        switch recorder.phase {
        case .recording:
            button.image = NSImage(systemSymbolName: "record.circle.fill", accessibilityDescription: "Glori is recording")
            button.contentTintColor = .systemRed
        case .preparing, .saving:
            button.image = NSImage(systemSymbolName: "record.circle", accessibilityDescription: "Glori recording status")
            button.contentTintColor = .systemOrange
        case .idle, .failed:
            button.image = NSImage(
                systemSymbolName: "rectangle.inset.filled.and.person.filled",
                accessibilityDescription: "Glori"
            )
            button.contentTintColor = nil
        }
        button.image?.isTemplate = true
    }

    private func startOutsideClickMonitor() {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.popover.performClose(nil) }
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
            self.outsideClickMonitor = nil
        }
    }
}
