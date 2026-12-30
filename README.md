# MTG Arena ultrawide fullscreen fix

MTG Arena drops out of fullscreen on ultrawide monitors (for example 3440×1440 or 2560×1080).
It happens when you queue, start a match, end a match or change screens.
You have to press Alt+Enter or change the settings again every time.

The Windows helpers watch the Arena window and restore borderless fullscreen after Arena switches
to windowed mode. The experimental Windows helper responds to window events, with a periodic
fallback. An experimental KWin script requests fullscreen in Steam Deck Desktop Mode.
The switch can still cause visible flicker; the helpers do not prevent Arena from changing modes.

- It does **not** change, patch or inject anything into the game files.
- The Windows helper moves and resizes the Arena window, handles display scaling, and stops when
  Arena closes.
- The Steam Deck helper requests fullscreen through KDE's window manager.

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

## Install (Steam Deck, Desktop Mode)

### Ultrawide display with Gamescope

Arena may reject an ultrawide resolution and force windowed mode. For a 3440×1440 display, the
following Steam launch option runs Arena at 2560×1440 and stretches the image to fill the screen:

1. Make sure `gamescope` is installed and close Arena.
2. In Steam, open **MTG Arena → Properties → General → Launch Options** and enter:
   ```
   gamescope -w 2560 -h 1440 -W 3440 -H 1440 -S stretch -f -- %command%
   ```
3. Close Properties and start Arena. Steam saves the launch option automatically.

Tested on a Steam Deck with a 3440×1440 display: Arena filled the screen without the flicker seen with
the Windows helper.

This stretches the image horizontally rather than adding native ultrawide support. Adjust the
output dimensions (`-W` and `-H`) for your display. To undo the change, remove the launch option.
If you already use launch options, combine them carefully rather than overwriting them.

### Experimental KWin watcher and Desktop shortcut

The Steam Deck uses KDE KWin rather than the Windows window manager. This install adds a small
KWin script that watches for the Arena window and requests fullscreen when Arena leaves it.
It does not fix Arena's internal ultrawide rendering; use Gamescope above if you need to stretch
the image to fill the display.

1. Download this repo and keep it in a folder on the Deck, for example
   `~/Documents/MTGA-Fullscreen`.
2. In Desktop Mode, open Konsole in that folder and run:
   ```bash
   bash ./Install-SteamDeck.sh
   ```
3. Log out of Desktop Mode and back in so KWin loads the enabled script.
4. Start Arena with the **MTG Arena (fullscreen)** shortcut on the Desktop. If KDE asks, allow
   the shortcut to launch.

The launcher starts Arena through Steam. The KWin watcher requests fullscreen if Arena switches
to windowed mode; its behavior with the game is not yet verified. It only targets windows whose
title or application class identifies MTG Arena; it does not modify game files. Keep this folder
in place while using the shortcut. The shortcut uses Arena's Steam icon when it is available. The
watcher stays enabled in Desktop Mode between launches.

The watcher handles existing and newly created Arena windows, including windows that receive
their title or Steam application class after appearing. It checks fullscreen again when the
window changes size or becomes active. It does not activate Arena or prevent
Alt+Tab. To deliberately use windowed mode, disable **MTG Arena Fullscreen** in KDE's KWin
Scripts settings. Fullscreen enforcement does not remove dark areas drawn inside the game
or change Arena's rendering resolution.

After updating the helper, run the installer again and log out of Desktop Mode and back in
to load the updated watcher.

To remove the Steam Deck watcher and shortcut, run:
```bash
kwriteconfig6 --file kwinrc --group Plugins --key mtga-steamdeck-fullscreenEnabled false
rm "$HOME/.local/share/kwin/scripts/mtga-steamdeck-fullscreen/contents/code/main.js" \
   "$HOME/.local/share/kwin/scripts/mtga-steamdeck-fullscreen/metadata.json"
```
Then delete the **MTG Arena (fullscreen)** Desktop shortcut and log out and back in. If you use
`XDG_DATA_HOME`, the watcher files are under that directory instead of `~/.local/share`.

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
- `MTGA-SteamDeck-Fullscreen.sh` and `Install-SteamDeck.sh` are for Steam Deck Desktop Mode; they
  are not needed on Windows.
- On Windows, if Wizards fixes the bug, you can delete the shortcut and the folder.

## License

MIT. Free to use, change and share.
