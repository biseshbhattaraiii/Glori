# Contributing to Glori

Thanks for helping. Glori is small on purpose, so the bar for new features is "does this keep the app simple?". Bug fixes, polish and docs are always welcome.

## Before you start

- For anything bigger than a small fix, open an issue first so we can agree on the approach.
- Search existing issues before filing a new one.
- Be kind. See the [Code of Conduct](CODE_OF_CONDUCT.md).

## Set up

You need:

- A Mac on Apple Silicon running macOS 14 or later (macOS 15+ to test Rapid Takes)
- Xcode 16 or later, or the Swift 6 toolchain

```sh
git clone https://github.com/biseshbhattaraiii/Glori.git
cd Glori
swift build              # debug build, fastest way to check it compiles
./scripts/build-app.sh   # release build, writes dist/Glori.app
open dist/Glori.app
```

You can also open `Package.swift` in Xcode and run the `Glori` scheme. Glori is a menu-bar app, so it has no Dock icon. Look for its icon in the menu bar.

### Permissions while developing

The build script signs the app ad hoc. macOS ties privacy permissions (Screen Recording, Microphone) to the code signature, so after a rebuild macOS may ask again or silently deny. If Rapid Takes stops working after a rebuild:

1. Quit Glori.
2. Open System Settings > Privacy & Security > Screen & System Audio Recording.
3. Remove Glori with the minus button, then start Glori and allow it again.

`tccutil reset ScreenCapture app.glori.Glori` does the same from the terminal.

## Project layout

```
Sources/Glori/
  GloriMain.swift            entry point, menu-bar only (no Dock icon)
  AppDelegate.swift          status item, popover, settings window
  AppState.swift             modes, surfaces, settings, saved in UserDefaults
  OverlayCoordinator.swift   decides which veil windows to show and where
  OverlayWindow.swift        the blur / dim / gradient veil itself
  HotKeyManager.swift        global shortcuts through Carbon RegisterEventHotKey
  ShortcutRecorderView.swift UI for changing shortcuts
  MenuView.swift             popover and settings UI (SwiftUI)
  RapidTakeRecorder.swift    screen recording through ScreenCaptureKit
Resources/Info.plist         bundle metadata and permission strings
scripts/                     build and packaging scripts
docs/                        user guide and media
```

More detail in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Making changes

1. Fork the repo and create a branch from `main` (`fix/focus-mode-flicker`, `feat/per-app-exclusions`).
2. Keep changes focused. One pull request per fix or feature.
3. Follow the style already in the file: Swift 6, `@MainActor` for UI code, no force unwraps in new code, no third-party dependencies without discussion.
4. Run `swift build -c release` before you push. CI runs the same build.
5. Test by hand on at least one display. If your change touches overlays, also try two displays and Option-to-reveal.
6. Update `README.md`, `docs/USAGE.md` and `CHANGELOG.md` when behaviour changes.
7. Open a pull request and fill in the template. Add a screenshot or short screen recording for anything visual.

## Ground rules for features

Glori stays:

- **Local only.** No network calls, accounts, analytics or telemetry.
- **Free.** No license checks, trials or locked features.
- **Light.** It runs all day in the menu bar, so watch CPU and energy use (check Activity Monitor before and after your change).

## Releasing (maintainers)

1. Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`.
2. Move the `Unreleased` notes in `CHANGELOG.md` under the new version.
3. Commit, then tag and push: `git tag v0.5.0 && git push origin v0.5.0`.
4. The `Release` workflow builds `Glori-<version>.zip` and attaches it to a GitHub release.
