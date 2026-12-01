import AppKit
import Carbon
import SwiftUI

struct ShortcutRecorderView: NSViewRepresentable {
    let shortcut: ShortcutBinding
    let onChange: (ShortcutBinding) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onChange: onChange)
    }

    func makeNSView(context: Context) -> ShortcutCaptureButton {
        let button = ShortcutCaptureButton(title: shortcut.displayString, target: nil, action: nil)
        button.bezelStyle = .rounded
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.onCapture = context.coordinator.onChange
        return button
    }

    func updateNSView(_ button: ShortcutCaptureButton, context: Context) {
        context.coordinator.onChange = onChange
        button.onCapture = context.coordinator.onChange
        if !button.isCapturing {
            button.title = shortcut.displayString
        }
    }

    final class Coordinator {
        var onChange: (ShortcutBinding) -> Void
        init(onChange: @escaping (ShortcutBinding) -> Void) {
            self.onChange = onChange
        }
    }
}

final class ShortcutCaptureButton: NSButton {
    var onCapture: ((ShortcutBinding) -> Void)?
    private(set) var isCapturing = false

    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        target = self
        action = #selector(beginCapture)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        target = self
        action = #selector(beginCapture)
    }

    @objc private func beginCapture() {
        isCapturing = true
        title = "Type shortcut…"
        window?.makeFirstResponder(self)
    }

    override func resignFirstResponder() -> Bool {
        let result = super.resignFirstResponder()
        if isCapturing {
            isCapturing = false
        }
        return result
    }

    override func keyDown(with event: NSEvent) {
        guard isCapturing, !event.isARepeat else {
            super.keyDown(with: event)
            return
        }

        if event.keyCode == UInt16(kVK_Escape) {
            isCapturing = false
            window?.makeFirstResponder(nil)
            return
        }

        let modifiers = event.modifierFlags.carbonModifiers
        guard modifiers != 0 else {
            NSSound.beep()
            return
        }

        onCapture?(ShortcutBinding(keyCode: UInt32(event.keyCode), modifiers: modifiers))
        isCapturing = false
        window?.makeFirstResponder(nil)
    }
}

private extension NSEvent.ModifierFlags {
    var carbonModifiers: UInt32 {
        var value: UInt32 = 0
        if contains(.control) { value |= UInt32(controlKey) }
        if contains(.option) { value |= UInt32(optionKey) }
        if contains(.shift) { value |= UInt32(shiftKey) }
        if contains(.command) { value |= UInt32(cmdKey) }
        return value
    }
}

extension ShortcutBinding {
    var displayString: String {
        var result = ""
        if modifiers & UInt32(controlKey) != 0 { result += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { result += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { result += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { result += "⌘" }
        return result + keyName
    }

    private var keyName: String {
        let names: [UInt32: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
            8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
            16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
            23: "5", 24: "=", 25: "9", 26: "7", 27: "−", 28: "8", 29: "0",
            30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 37: "L",
            38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/",
            45: "N", 46: "M", 47: ".", 49: "Space", 36: "↩", 48: "⇥",
            123: "←", 124: "→", 125: "↓", 126: "↑",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
            98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"
        ]
        return names[keyCode] ?? "Key (keyCode)"
    }
}
