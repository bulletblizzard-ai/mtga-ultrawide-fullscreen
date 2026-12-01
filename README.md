# MTG Arena ultrawide fullscreen fix

MTG Arena drops out of fullscreen on ultrawide monitors (for example 3440×1440 or 2560×1080).
It happens when you queue, start a match, end a match or change screens.
You have to press Alt+Enter or change the settings again every time.

This small helper fixes that. It watches the Arena window, and when Arena switches to windowed mode,
it puts the window back to borderless fullscreen within about a second.

- It does **not** change, patch or inject anything into the game files.
- It only moves and resizes the Arena window, like Windows itself does.
- It works with Windows display scaling (for example 125%).
- It stops by itself when Arena closes.

## Why does this happen?

Arena checks the screen shape before and after every match. Screens wider than about 16:9 are treated
as "not allowed", and the game forces windowed mode. Many players have reported this, for example on the
[Wizards feedback forum](https://feedback.wizards.com/forums/918667-mtg-arena-bugs-product-suggestions/suggestions/48839543-mtg-arena-switches-to-windowed-mode-constantly-for)
and on [Steam](https://steamcommunity.com/app/2141910/discussions/0/4844274022649481634/).

## Install (Windows, Steam version of Arena)

1. Download this repo: **Code → Download ZIP**, and unzip it to a folder you keep, for example `Documents\MTGA-Fullscreen`.
2. Open PowerShell in that folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Install.ps1
   ```
3. Start Arena with the new Desktop shortcut **MTG Arena (fullscreen)**.

Optional, in Steam → MTG Arena → Properties → Launch Options:
```
-window-mode borderless -screen-fullscreen 1 -screen-width 3440 -screen-height 1440
```
(Use your own monitor resolution.)

## Run it by hand

```powershell
powershell -ExecutionPolicy Bypass -File .\MTGA-Fullscreen.ps1 -Launch
```
Without `-Launch` it waits up to 5 minutes for you to start Arena yourself.

## Log

The helper writes `mtga-helper.log` next to the script. A working fix looks like this:
```
windowed (2578x1487 at 431,0) -> borderless 3440x1440, now 3440x1440 at 0,0 after 1 tries (fix #1)
```

## Notes

- Steam app id 2141910 is used for `-Launch`. If you use the standalone (non-Steam) Arena, start Arena yourself and run the script without `-Launch`.
- If Wizards fixes the bug, you can simply delete the shortcut and the folder.

## License

MIT. Free to use, change and share.
