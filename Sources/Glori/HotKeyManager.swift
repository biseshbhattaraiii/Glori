import AppKit
import Carbon

@MainActor
final class HotKeyManager {
    private weak var state: AppState?
    private let startRecording: () -> Void
    private var eventHandler: EventHandlerRef?
    private var hotKeys: [EventHotKeyRef] = []

    init(state: AppState, startRecording: @escaping () -> Void) {
        self.state = state
        self.startRecording = startRecording
        state.onShortcutChange = { [weak self] in self?.reload() }
        installHandler()
        reload()
    }

    func reload() {
        hotKeys.forEach { _ = UnregisterEventHotKey($0) }
        hotKeys.removeAll()
        guard state?.keyboardShortcuts == true else { return }

        var failed: [String] = []
        for action in ShortcutAction.allCases {
            guard let shortcut = state?.shortcutBindings[action] else { continue }
            if !register(id: hotKeyID(for: action), shortcut: shortcut) {
                failed.append(action.title)
            }
        }
        state?.shortcutRegistrationIssue = failed.isEmpty
            ? nil
            : "macOS reserved the shortcut for \(failed.joined(separator: ", ")). Choose another combination."
    }

    private func installHandler() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, event, userData in
            guard let event, let userData else { return noErr }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr else { return status }
            Task { @MainActor in manager.activate(id: hotKeyID.id) }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventSpec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }

    private func register(id: UInt32, shortcut: ShortcutBinding) -> Bool {
        var reference: EventHotKeyRef?
        let signature = OSType(0x474C4F52) // GLOR
        let hotKeyID = EventHotKeyID(signature: signature, id: id)
        if RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &reference
        ) == noErr, let reference {
            hotKeys.append(reference)
            return true
        }
        return false
    }

    private func activate(id: UInt32) {
        switch id {
        case 1: state?.mode = .standard
        case 2: state?.mode = .ambience
        case 3: state?.mode = .focus
        case 4: startRecording()
        default: break
        }
    }

    private func hotKeyID(for action: ShortcutAction) -> UInt32 {
        switch action {
        case .standard: 1
        case .ambience: 2
        case .focus: 3
        case .recordScreen: 4
        }
    }
}
