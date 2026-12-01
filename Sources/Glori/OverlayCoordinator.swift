import AppKit
import Combine
import CoreGraphics

@MainActor
final class OverlayCoordinator {
    private let state: AppState
    private var windows: [CGDirectDisplayID: OverlayWindow] = [:]
    private var timer: Timer?
    private var workspaceObserver: NSObjectProtocol?
    private var screenObserver: NSObjectProtocol?
    private var gradientPhase: CGFloat = 0
    private var focusTargetPID: pid_t?

    private var lastMousePoint = NSEvent.mouseLocation
    private var lastHorizontalDirection = 0
    private var shakeReversals = 0
    private var shakeStartedAt = Date()
    private var shakeCooldownUntil = Date.distantPast

    init(state: AppState) {
        self.state = state
        state.onVisualChange = { [weak self] in self?.refresh() }
        updateFocusTarget(from: NSWorkspace.shared.frontmostApplication)

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateFocusTarget(from: NSWorkspace.shared.frontmostApplication)
                self?.refresh()
            }
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.rebuildWindows()
                self?.refresh()
            }
        }

        rebuildWindows()
        timer = Timer.scheduledTimer(withTimeInterval: 0.10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        refresh()
    }

    func refresh() {
        guard state.mode != .standard, !isRevealKeyPressed else {
            windows.values.forEach { $0.orderOut(nil) }
            return
        }

        if NSWorkspace.shared.frontmostApplication?.processIdentifier == ProcessInfo.processInfo.processIdentifier {
            windows.values.forEach { $0.orderOut(nil) }
            return
        }

        let targetScreens = screensToCover
        let targetIDs = Set(targetScreens.compactMap(\.displayID))
        let clearRects = state.mode == .focus ? activeApplicationWindowRects() : []

        for screen in targetScreens {
            guard let id = screen.displayID else { continue }
            let window = windows[id] ?? makeWindow(for: screen, id: id)
            window.level = state.mode == .ambience ? .desktopVeil : .focusVeil
            window.update(
                screen: screen,
                surface: state.activeSurface,
                strength: state.activeStrength,
                clearRects: clearRects,
                gradientPhase: gradientPhase,
                wallpaperImage: state.wallpaperImage
            )
            window.orderFrontRegardless()
        }

        windows.forEach { id, window in
            if !targetIDs.contains(id) { window.orderOut(nil) }
        }
    }

    private func tick() {
        if state.liveGradient, state.activeSurface == .wallpaper {
            gradientPhase += 0.018
        }
        detectShakeIfNeeded()
        refresh()
    }

    private var isRevealKeyPressed: Bool {
        CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate)
    }

    private var screensToCover: [NSScreen] {
        if state.applyAllDisplays { return NSScreen.screens }
        let mouse = NSEvent.mouseLocation
        return [NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main].compactMap { $0 }
    }

    private func rebuildWindows() {
        let validIDs = Set(NSScreen.screens.compactMap(\.displayID))
        for (id, window) in windows where !validIDs.contains(id) {
            window.close()
            windows.removeValue(forKey: id)
        }
        for screen in NSScreen.screens {
            guard let id = screen.displayID, windows[id] == nil else { continue }
            windows[id] = OverlayWindow(screen: screen)
        }
    }

    private func makeWindow(for screen: NSScreen, id: CGDirectDisplayID) -> OverlayWindow {
        let window = OverlayWindow(screen: screen)
        windows[id] = window
        return window
    }

    private func activeApplicationWindowRects() -> [CGRect] {
        let pid = focusTargetPID ?? NSWorkspace.shared.frontmostApplication?.processIdentifier
        guard let pid else { return [] }
        guard pid != ProcessInfo.processInfo.processIdentifier else { return [] }

        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowInfo = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        let mainHeight = NSScreen.screens.first(where: { $0.displayID == CGMainDisplayID() })?.frame.height
            ?? NSScreen.main?.frame.height
            ?? 0

        return windowInfo.compactMap { info in
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? Int,
                  ownerPID == Int(pid),
                  let layer = info[kCGWindowLayer as String] as? Int,
                  layer >= 0,
                  layer < 30,
                  let alpha = info[kCGWindowAlpha as String] as? Double,
                  alpha > 0.01,
                  let boundsValue = info[kCGWindowBounds as String],
                  let boundsDictionary = boundsValue as? NSDictionary,
                  let cgRect = CGRect(dictionaryRepresentation: boundsDictionary),
                  cgRect.width > 40,
                  cgRect.height > 40 else {
                return nil
            }

            return CGRect(
                x: cgRect.minX,
                y: mainHeight - cgRect.maxY,
                width: cgRect.width,
                height: cgRect.height
            ).insetBy(dx: -1, dy: -1)
        }
    }

    private func updateFocusTarget(from application: NSRunningApplication?) {
        guard let application else { return }
        guard application.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }

        let bundleIdentifier = application.bundleIdentifier ?? ""
        let name = application.localizedName ?? ""
        let isScreenshotTool = bundleIdentifier.contains("screencapture") || name == "Screenshot"
        guard !isScreenshotTool else { return }

        focusTargetPID = application.processIdentifier
    }

    private func detectShakeIfNeeded() {
        guard state.shakeMouse, Date() >= shakeCooldownUntil else { return }

        let point = NSEvent.mouseLocation
        let deltaX = point.x - lastMousePoint.x
        lastMousePoint = point
        guard abs(deltaX) > 18 else { return }

        let direction = deltaX > 0 ? 1 : -1
        if lastHorizontalDirection != 0, direction != lastHorizontalDirection {
            if Date().timeIntervalSince(shakeStartedAt) > 0.75 {
                shakeStartedAt = Date()
                shakeReversals = 0
            }
            shakeReversals += 1
        }
        lastHorizontalDirection = direction

        if shakeReversals >= 4 {
            shakeReversals = 0
            shakeCooldownUntil = Date().addingTimeInterval(1.2)
            state.toggleFromShake()
        }
    }
}

private extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}

private extension NSWindow.Level {
    static let desktopVeil = NSWindow.Level(
        rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1
    )
    static let focusVeil = NSWindow.Level(
        rawValue: Int(CGWindowLevelForKey(.floatingWindow))
    )
}
