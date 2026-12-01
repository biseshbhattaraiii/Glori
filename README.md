<div align="center">

# Glori

**Make a busy Mac desktop calm or presentation-ready in one keystroke.**

A tiny, native macOS menu-bar app. No windows get moved. No account. No network. Free and open source.

[![CI](https://github.com/biseshbhattaraiii/Glori/actions/workflows/ci.yml/badge.svg)](https://github.com/biseshbhattaraiii/Glori/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![Swift 6](https://img.shields.io/badge/Swift-6-orange?logo=swift)

[Download](#install) · [How to use](docs/USAGE.md) · [Demo](#demo) · [Contribute](CONTRIBUTING.md)

<img src="docs/media/modes.svg" alt="Glori's three modes: Standard, Ambience and Focus" width="900">

</div>

## Why Glori

You are about to share your screen, record a demo, or just think. Your desktop has 40 files on it, eight apps open and a wallpaper you picked three years ago. Glori hides the noise without touching anything:

- **Ambience** veils the desktop (wallpaper and icons) and keeps every app window visible.
- **Focus** keeps only the app you are using clear and veils everything else. Switch apps and the clear area follows you.
- **Rapid Takes** records the screen with one shortcut, including system audio, your mic and click highlights, and saves numbered takes into one folder.

Hold **Option** at any time to peek at the real desktop.

## Demo

<!-- To add a recorded demo, follow docs/DEMO.md and drop the file at docs/media/demo.gif, then uncomment the next line. -->
<!-- <img src="docs/media/demo.gif" alt="Glori demo" width="900"> -->

Try it yourself in 60 seconds after installing:

1. Click the Glori icon in the menu bar.
2. Press **⌃⌥F** (Control-Option-F). Everything except your current app goes soft.
3. Click a different window. The clear area jumps to it.
4. Hold **⌥ Option**. The veil disappears while you hold it.
5. Press **⌃⌥A** for Ambience, then pick **Wallpaper** in the popover for an animated gradient.
6. Press **⌃⌥R** to start a Rapid Take, talk for a few seconds, press **⌃⌥R** again. Click **Show Takes** to see the MP4.
7. Press **⌃⌥S** to go back to normal.

## Install

### Download (easiest)

1. Grab `Glori-<version>.zip` from the [latest release](https://github.com/biseshbhattaraiii/Glori/releases/latest).
2. Unzip it and drag **Glori.app** into **Applications**.
3. Open it. Glori is not notarized by Apple yet, so the first time macOS will block it. Either:
   - Right-click Glori.app, choose **Open**, then **Open** again, or
   - Go to **System Settings > Privacy & Security** and click **Open Anyway**, or
   - Run `xattr -dr com.apple.quarantine /Applications/Glori.app` in Terminal.

Glori lives in the menu bar. It has no Dock icon.

### Build from source

Needs Xcode 16+ (Swift 6) on Apple Silicon.

```sh
git clone https://github.com/biseshbhattaraiii/Glori.git
cd Glori
./scripts/build-app.sh
open dist/Glori.app
```

## Features

| | |
|---|---|
| **Three modes** | Standard, Ambience, Focus. Each remembers its own settings. |
| **Three surfaces** | Blur, Dim (subtle, balanced, strong) or Wallpaper (animated gradient or your own image). |
| **Peek** | Hold Option to see the real desktop. |
| **Shake to toggle** | Optional. Shake the mouse left-right to switch the veil on or off. |
| **Rapid Takes** | One-key screen recording to MP4 with system audio, microphone, cursor and click highlights. Records the display under the pointer. macOS 15+. |
| **Custom shortcuts** | Change every shortcut in Settings. |
| **Multi-display** | Veil every display or just the one under the pointer. |
| **Launch at login** | One toggle. |
| **Private** | No network code at all. Settings stay in `UserDefaults`, recordings in `~/Movies/Glori`. |

## Default shortcuts

| Action | Shortcut |
|---|---|
| Standard | ⌃⌥S |
| Ambience | ⌃⌥A |
| Focus | ⌃⌥F |
| Start or stop a Rapid Take | ⌃⌥R |
| Peek at the desktop | Hold ⌥ |

All of these can be changed in **Glori > Settings > Shortcuts**.

## Permissions

Glori only asks for what Rapid Takes needs, and only when you first use it:

- **Screen & System Audio Recording** to capture the display.
- **Microphone** to add your voice.

Ambience, Focus and Peek work without any permission. Full details in [docs/USAGE.md](docs/USAGE.md#permissions).

## Requirements

- macOS 14 Sonoma or later (Rapid Takes needs macOS 15 Sequoia; on 14 the button opens the built-in Screenshot app instead)
- Apple Silicon Mac

## Docs

- [User guide](docs/USAGE.md): every setting, tips and troubleshooting
- [Recording a demo](docs/DEMO.md)
- [Architecture](docs/ARCHITECTURE.md): how the overlay and recorder work
- [Changelog](CHANGELOG.md)

## Contributing

Bug reports, ideas and pull requests are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md). Please follow the [Code of Conduct](CODE_OF_CONDUCT.md), and report security issues privately as described in [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE). Free to use, change and share.
