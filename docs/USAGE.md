# Glori user guide

- [The menu-bar popover](#the-menu-bar-popover)
- [Modes](#modes)
- [Surfaces](#surfaces)
- [Peek with Option](#peek-with-option)
- [Rapid Takes](#rapid-takes)
- [Settings](#settings)
- [Permissions](#permissions)
- [Tips for presenting and recording](#tips-for-presenting-and-recording)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)

## The menu-bar popover

Click the Glori icon in the menu bar. From the popover you can:

- Pick a mode (Standard, Ambience, Focus).
- Choose the surface and intensity for the current mode.
- Start or stop a Rapid Take and open the takes folder.
- Open Settings, or quit with ⌘Q.

The icon turns red while a Rapid Take is recording and orange while it starts or saves.

## Modes

| Mode | What you see | Good for |
|---|---|---|
| **Standard** | Your normal desktop. Glori does nothing. | Everyday work |
| **Ambience** | Wallpaper and desktop icons are veiled. Every app window stays visible and usable. | Screen sharing a messy desktop, calmer workspace |
| **Focus** | Only the windows of the frontmost app are clear. Everything else is veiled. | Demos, recordings, deep work |

Focus follows you: click another app and its windows become the clear ones. Glori ignores the built-in Screenshot tool, so taking a screenshot does not move the clear area.

The veil never takes clicks. You can still click through it to switch apps.

## Surfaces

Ambience and Focus each remember their own surface:

- **Blur**: frosted glass over everything behind it.
- **Dim**: a dark layer. Intensity is Subtle, Balanced or Strong.
- **Wallpaper**: a slow animated gradient by default. Click **Choose** to use your own image instead, and turn **Animate** off for a still gradient.

## Peek with Option

Hold **⌥ Option** and the veil disappears. Let go and it comes back. No setting needed.

## Rapid Takes

Rapid Takes is a one-key recorder for quick demos and async updates. Needs macOS 15 or later.

1. Press **⌃⌥R** (or click the record button in the popover).
2. Glori records the display your pointer is on. If you were in Standard mode, it switches to Focus so the recording looks clean.
3. Press **⌃⌥R** again to stop. You hear a chime when the file is saved.
4. Press **⌃⌥R** again for the next take.

Every take from one app session lands in the same folder:

```
~/Movies/Glori/Rapid Takes/Session 2026-12-01 at 10.15.02/
  Take 01 — 10.15.07.mp4
  Take 02 — 10.17.40.mp4
```

Each MP4 is H.264 at 30 fps with the cursor, click highlights, system audio and your microphone. Glori's own sounds are left out. The menu bar is not recorded.

On macOS 14 the record button opens Apple's Screenshot app instead.

## Settings

Open from the gear in the popover.

**General**
- *Launch at login*: start Glori when you log in.
- *Shake mouse to toggle the veil*: shake the pointer left and right quickly to switch between Standard and your last mode.
- *Apply to all displays*: on by default. Turn off to veil only the display under the pointer.

**Shortcuts**
- *Enable keyboard shortcuts*: turn all global shortcuts on or off.
- Click any shortcut, then press the new key combination. If you pick one that another Glori action already uses, the two swap.
- If macOS or another app owns a combination, Glori shows a warning. Pick a different one.
- *Restore Defaults* puts everything back.

## Permissions

| Permission | When it is asked | Why |
|---|---|---|
| Screen & System Audio Recording | First Rapid Take | To capture the display and system sound |
| Microphone | First Rapid Take | To include your voice |

Ambience, Focus, Peek and shortcuts need no permission.

If you denied a permission by mistake, click **Permissions** under the Rapid Takes card, or go to **System Settings > Privacy & Security**, turn Glori on, then quit and reopen Glori.

## Tips for presenting and recording

- Use **Focus + Blur** for product demos. Viewers only see the app you are talking about.
- Use **Ambience + Wallpaper** with your own brand image when sharing a full screen on a call.
- Hide desktop icons and the Dock for an even cleaner look: `defaults write com.apple.finder CreateDesktop false; killall Finder` (set back to `true` to undo).
- Record several short Rapid Takes instead of one long one. They are numbered, so trimming and ordering later is easy.

## Troubleshooting

**macOS says Glori "can't be opened" or "is damaged".**
The download is not notarized yet. Right-click Glori.app, choose Open, or run:
```sh
xattr -dr com.apple.quarantine /Applications/Glori.app
```

**A shortcut does nothing.**
Another app may own it. Check Settings > Shortcuts for a warning and pick a different combination.

**Rapid Takes says to check permissions, even though I allowed them.**
This often happens after updating or rebuilding Glori, because macOS links the permission to the exact app build. Remove Glori from Screen & System Audio Recording in System Settings, reopen Glori and allow it again.

**Focus mode leaves part of a window veiled.**
Glori reads window positions every 0.1 s. Very fast animations (like a window zooming open) can lag for a moment. If a window stays wrong, file an issue with the app name.

**Launch at login does not stick.**
This needs Glori to run from `/Applications`, not from the Downloads folder or a build folder.

## Uninstall

1. Quit Glori from the popover.
2. Drag Glori.app to the Trash.
3. Optional: remove settings with `defaults delete app.glori.Glori`.
4. Optional: delete recordings in `~/Movies/Glori`.
