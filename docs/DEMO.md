# Recording the demo

The README has a slot for `docs/media/demo.gif`. Here is how to make one that looks good and stays small. Glori can record its own demo.

## 1. Set the stage

- Use a 1440×900 or similar display (or set a smaller resolution in System Settings > Displays) so text stays readable once scaled down.
- Open two or three real-looking windows, for example Safari, Notes and Finder, overlapping a little.
- Leave a few icons on the desktop and a colourful wallpaper. The "before" needs to look busy.
- Turn off notifications (Focus > Do Not Disturb).

## 2. Shot list (about 25 seconds)

| Time | Action | What viewers see |
|---|---|---|
| 0 to 3 s | Standard mode, move the pointer around | The busy desktop |
| 3 to 7 s | Press ⌃⌥A | Wallpaper and icons go soft, windows stay |
| 7 to 12 s | Press ⌃⌥F, click Safari, then Notes | Only the active app is clear, the clear area follows the click |
| 12 to 15 s | Hold ⌥ Option, let go | The real desktop peeks through |
| 15 to 20 s | Open the popover, switch the surface to Wallpaper | Animated gradient behind the active app |
| 20 to 25 s | Press ⌃⌥S | Back to normal |

## 3. Record

Use **Rapid Takes** (⌃⌥R to start, ⌃⌥R to stop). Do two or three takes and keep the best. Files land in `~/Movies/Glori/Rapid Takes/`.

Note that Rapid Takes switches Standard mode to Focus when it starts. To capture the "before" shot, start in Focus, then press ⌃⌥S right after recording starts. Or use ⌘⇧5 to record instead.

## 4. Convert to a small GIF

Install ffmpeg (`brew install ffmpeg`), then:

```sh
IN="Take 01.mp4"
ffmpeg -i "$IN" -vf "fps=15,scale=1200:-1:flags=lanczos,palettegen=stats_mode=diff" -y /tmp/palette.png
ffmpeg -i "$IN" -i /tmp/palette.png -lavfi "fps=15,scale=1200:-1:flags=lanczos[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=5" -y docs/media/demo.gif
```

Aim for under 8 MB so GitHub shows it inline. If it is bigger, lower `fps` to 12 or `scale` to 960.

A short MP4 also works: drag it into a GitHub issue or PR comment, copy the `user-attachments` URL GitHub gives you, and paste that URL on its own line in the README.

## 5. Add it to the README

In `README.md`, uncomment the `demo.gif` line in the Demo section.

## Screenshots

For still images use ⌘⇧4, then Space, then click the popover to capture it with its shadow. Save as `docs/media/popover.png` and `docs/media/settings.png`.
