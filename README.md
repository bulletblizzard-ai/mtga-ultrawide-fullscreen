# MTG Arena ultrawide fullscreen fix

MTG Arena drops out of fullscreen on ultrawide monitors (for example 3440×1440 or 2560×1080).
It happens when you queue, start a match, end a match or change screens.
You have to press Alt+Enter or change the settings again every time.

This helper watches the Arena window and restores borderless fullscreen after Arena switches to
windowed mode. The experimental helper responds to window events, with a periodic fallback.
The switch can still cause visible flicker, especially at startup; it does not prevent Arena
from changing modes.

- It does **not** change, patch or inject anything into the game files.
- It only moves and resizes the Arena window, like Windows itself does.
- It works with Windows display scaling (for example 125%).
- It stops by itself when Arena closes.

## Why does this happen?

Players have reported Arena forcing windowed mode on ultrawide monitors, for example on the
[Wizards feedback forum](https://feedback.wizards.com/forums/918667-mtg-arena-bugs-product-suggestions/suggestions/48839543-mtg-arena-switches-to-windowed-mode-constantly-for)
and on [Steam](https://steamcommunity.com/app/2141910/discussions/0/4844274022649481634/).

## Install (Windows, Steam version of Arena)

1. Download this repo: **Code → Download ZIP**, and unzip it to a folder you keep, for example `Documents\MTGA-Fullscreen`.
2. Open PowerShell in that folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Install.ps1
   ```
3. Start Arena with the new Desktop shortcut **MTG Arena (fullscreen)**. The installer points it
   to the experimental event-driven helper.

If upgrading, close Arena first and wait for any previous helper to stop. Running the installer
again updates the existing shortcut. Do not run both helpers at the same time.

Optional, in Steam → MTG Arena → Properties → Launch Options:
```
-window-mode borderless -screen-fullscreen 1 -screen-width 3440 -screen-height 1440
```
(Use your own monitor resolution.)

## Run it by hand

```powershell
powershell -ExecutionPolicy Bypass -File .\MTGA-Fullscreen-Experimental.ps1 -Launch
```
Without `-Launch` it waits up to 5 minutes for you to start Arena yourself.

## Log

The experimental helper writes `mtga-helper-experimental.log` next to the script. A correction
request looks like this:
```
Requested borderless 3440x1440 at 0,0 (previously 2578x1487)
```

## Notes

- Steam app id 2141910 is used for `-Launch`. If you use the standalone (non-Steam) Arena, start Arena yourself and run the script without `-Launch`.
- The original polling helper remains available as `MTGA-Fullscreen.ps1` if the experimental helper does not work for you.
- If Wizards fixes the bug, you can simply delete the shortcut and the folder.

## License

MIT. Free to use, change and share.
