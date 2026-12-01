# Architecture

Glori is a Swift Package with one executable target, wrapped into an `.app` bundle by `scripts/build-app.sh`. It uses AppKit for windows and the status item, SwiftUI for the popover and settings, and no third-party code.

```
          ┌───────────────┐   hotkeys   ┌───────────────┐
          │ HotKeyManager │────────────▶│   AppState    │◀──── MenuView / SettingsView
          └───────────────┘             │ (UserDefaults)│
                 │ ⌃⌥R                  └──────┬────────┘
                 ▼                             │ onVisualChange
        ┌───────────────────┐                  ▼
        │ RapidTakeRecorder │         ┌────────────────────┐   per display
        │ (ScreenCaptureKit)│         │ OverlayCoordinator │──────────────▶ OverlayWindow
        └───────────────────┘         └────────────────────┘                (blur / dim / paint)
```

## AppState

`AppState` is the single source of truth: current mode, per-mode surface and intensity, shortcuts, wallpaper and general settings. Every property saves itself to `UserDefaults` and calls `onVisualChange` or `onShortcutChange` so the coordinator and hotkey manager react.

## Overlays

`OverlayCoordinator` keeps one `OverlayWindow` per display (keyed by `CGDirectDisplayID`) and rebuilds them when displays change. A 10 Hz timer:

1. Hides every overlay in Standard mode, while Option is held, or while Glori itself is frontmost.
2. In Focus mode, reads on-screen window bounds for the frontmost app with `CGWindowListCopyWindowInfo` (bounds only, no window contents, so no permission is needed) and converts them to Cocoa coordinates.
3. Updates each overlay with the surface, intensity, clear rectangles and gradient phase.
4. Checks for a mouse shake if that setting is on.

`OverlayWindow` is a borderless, click-through `NSPanel` that joins all Spaces. Its level decides the mode:

- **Ambience** sits just above the desktop icons, so app windows draw on top of it.
- **Focus** sits at the floating level, above normal windows, and cuts holes where the active app's windows are.

Blur uses `NSVisualEffectView` with a layer mask for the holes. Dim and Wallpaper are drawn in `PaintedSurfaceView` with an even-odd path that leaves the same holes clear.

## Shortcuts

`HotKeyManager` registers global hotkeys with Carbon's `RegisterEventHotKey`. This works without Accessibility permission. Registration failures are shown in Settings so users can pick another combination.

## Rapid Takes

`RapidTakeRecorder` is the observable UI model. On macOS 15+ it drives a private `RapidTakeEngine`, which:

1. Picks the display under the pointer.
2. Builds an `SCStream` with cursor, click highlights, system audio (excluding Glori's own sounds) and microphone.
3. Attaches an `SCRecordingOutput` that writes H.264 MP4 straight to disk, so there is no custom encoding code.
4. Reports start, finish and failure back to the model, which updates the menu-bar icon.

On macOS 14 it opens the system Screenshot app instead.

## Ideas for contributors

Good places to start are listed under the `good first issue` label. Larger ideas worth discussing in an issue first:

- Exclude specific apps from Focus (for example, keep a chat window clear).
- Notarized builds and Homebrew cask.
- Unit tests for `AppState` (it already takes an injectable `UserDefaults`).
