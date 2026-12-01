import AppKit
import Combine
import ServiceManagement

enum VeilMode: String, CaseIterable, Identifiable {
    case standard
    case ambience
    case focus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Standard"
        case .ambience: "Ambience"
        case .focus: "Focus"
        }
    }

    var subtitle: String {
        switch self {
        case .standard: "Desktop as usual"
        case .ambience: "Calm the desktop, keep every app"
        case .focus: "Keep only the active app clear"
        }
    }

    var symbol: String {
        switch self {
        case .standard: "rectangle"
        case .ambience: "square.3.layers.3d"
        case .focus: "rectangle.inset.filled"
        }
    }
}

enum VeilSurface: String, CaseIterable, Identifiable {
    case blur
    case dim
    case wallpaper

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum DimStrength: String, CaseIterable, Identifiable {
    case subtle
    case balanced
    case strong

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var opacity: CGFloat {
        switch self {
        case .subtle: 0.28
        case .balanced: 0.52
        case .strong: 0.76
        }
    }
}

enum ShortcutAction: String, CaseIterable, Identifiable, Codable {
    case standard
    case ambience
    case focus
    case recordScreen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Standard"
        case .ambience: "Ambience"
        case .focus: "Focus"
        case .recordScreen: "Rapid Takes"
        }
    }
}

struct ShortcutBinding: Codable, Equatable {
    let keyCode: UInt32
    let modifiers: UInt32

    static let defaults: [ShortcutAction: ShortcutBinding] = [
        .standard: ShortcutBinding(keyCode: 1, modifiers: 6144),  // S, Control + Option
        .ambience: ShortcutBinding(keyCode: 0, modifiers: 6144),  // A, Control + Option
        .focus: ShortcutBinding(keyCode: 3, modifiers: 6144),     // F, Control + Option
        .recordScreen: ShortcutBinding(keyCode: 15, modifiers: 6144) // R, Control + Option
    ]
}

@MainActor
final class AppState: ObservableObject {
    private enum Key {
        static let mode = "mode"
        static let ambienceSurface = "ambienceSurface"
        static let focusSurface = "focusSurface"
        static let ambienceStrength = "ambienceStrength"
        static let focusStrength = "focusStrength"
        static let liveGradient = "liveGradient"
        static let shakeMouse = "shakeMouse"
        static let applyAllDisplays = "applyAllDisplays"
        static let keyboardShortcuts = "keyboardShortcuts"
        static let shortcutBindings = "shortcutBindings"
        static let launchAtLogin = "launchAtLogin"
        static let wallpaperPath = "wallpaperPath"
    }

    private let defaults: UserDefaults
    var onVisualChange: (() -> Void)?
    var onShortcutChange: (() -> Void)?

    @Published var mode: VeilMode {
        didSet {
            defaults.set(mode.rawValue, forKey: Key.mode)
            if mode != .standard { lastActiveMode = mode }
            onVisualChange?()
        }
    }

    @Published var ambienceSurface: VeilSurface {
        didSet { persist(ambienceSurface.rawValue, key: Key.ambienceSurface) }
    }

    @Published var focusSurface: VeilSurface {
        didSet { persist(focusSurface.rawValue, key: Key.focusSurface) }
    }

    @Published var ambienceStrength: DimStrength {
        didSet { persist(ambienceStrength.rawValue, key: Key.ambienceStrength) }
    }

    @Published var focusStrength: DimStrength {
        didSet { persist(focusStrength.rawValue, key: Key.focusStrength) }
    }

    @Published var liveGradient: Bool {
        didSet { persist(liveGradient, key: Key.liveGradient) }
    }

    @Published var shakeMouse: Bool {
        didSet { persist(shakeMouse, key: Key.shakeMouse) }
    }

    @Published var applyAllDisplays: Bool {
        didSet { persist(applyAllDisplays, key: Key.applyAllDisplays) }
    }

    @Published var keyboardShortcuts: Bool {
        didSet {
            defaults.set(keyboardShortcuts, forKey: Key.keyboardShortcuts)
            onShortcutChange?()
        }
    }

    @Published private(set) var shortcutBindings: [ShortcutAction: ShortcutBinding] {
        didSet {
            if let data = try? JSONEncoder().encode(shortcutBindings) {
                defaults.set(data, forKey: Key.shortcutBindings)
            }
            onShortcutChange?()
        }
    }

    @Published var shortcutRegistrationIssue: String?

    @Published var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: Key.launchAtLogin)
            updateLaunchAtLogin()
        }
    }

    private(set) var lastActiveMode: VeilMode = .focus
    @Published private(set) var wallpaperImage: NSImage?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        mode = VeilMode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .standard
        ambienceSurface = VeilSurface(rawValue: defaults.string(forKey: Key.ambienceSurface) ?? "") ?? .blur
        focusSurface = VeilSurface(rawValue: defaults.string(forKey: Key.focusSurface) ?? "") ?? .blur
        ambienceStrength = DimStrength(rawValue: defaults.string(forKey: Key.ambienceStrength) ?? "") ?? .balanced
        focusStrength = DimStrength(rawValue: defaults.string(forKey: Key.focusStrength) ?? "") ?? .balanced
        liveGradient = defaults.object(forKey: Key.liveGradient) as? Bool ?? true
        shakeMouse = defaults.bool(forKey: Key.shakeMouse)
        applyAllDisplays = defaults.object(forKey: Key.applyAllDisplays) as? Bool ?? true
        keyboardShortcuts = defaults.object(forKey: Key.keyboardShortcuts) as? Bool ?? true
        if let data = defaults.data(forKey: Key.shortcutBindings),
           let saved = try? JSONDecoder().decode([ShortcutAction: ShortcutBinding].self, from: data) {
            shortcutBindings = ShortcutBinding.defaults.merging(saved) { _, saved in saved }
        } else {
            shortcutBindings = ShortcutBinding.defaults
        }
        shortcutRegistrationIssue = nil
        launchAtLogin = SMAppService.mainApp.status == .enabled
        if let wallpaperPath = defaults.string(forKey: Key.wallpaperPath) {
            wallpaperImage = NSImage(contentsOfFile: wallpaperPath)
        }
        if mode != .standard { lastActiveMode = mode }
    }

    var activeSurface: VeilSurface {
        mode == .ambience ? ambienceSurface : focusSurface
    }

    var activeStrength: DimStrength {
        mode == .ambience ? ambienceStrength : focusStrength
    }

    func toggleFromShake() {
        mode = mode == .standard ? lastActiveMode : .standard
    }

    func shortcut(for action: ShortcutAction) -> ShortcutBinding {
        shortcutBindings[action] ?? ShortcutBinding.defaults[action]!
    }

    func setShortcut(_ shortcut: ShortcutBinding, for action: ShortcutAction) {
        var updated = shortcutBindings
        if let conflictingAction = updated.first(where: { $0.key != action && $0.value == shortcut })?.key {
            updated[conflictingAction] = updated[action]
        }
        updated[action] = shortcut
        shortcutBindings = updated
    }

    func resetShortcuts() {
        shortcutBindings = ShortcutBinding.defaults
    }

    func setWallpaper(url: URL?) {
        if let url, let image = NSImage(contentsOf: url) {
            defaults.set(url.path, forKey: Key.wallpaperPath)
            wallpaperImage = image
        } else {
            defaults.removeObject(forKey: Key.wallpaperPath)
            wallpaperImage = nil
        }
        onVisualChange?()
    }

    private func persist(_ value: Any, key: String) {
        defaults.set(value, forKey: key)
        onVisualChange?()
    }

    private func updateLaunchAtLogin() {
        do {
            if launchAtLogin {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Registration only succeeds from a signed application bundle.
        }
    }
}
