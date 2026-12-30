#!/usr/bin/env bash
set -euo pipefail

script_id='mtga-steamdeck-fullscreen'
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
package_dir="${XDG_DATA_HOME:-"$HOME/.local/share"}/kwin/scripts/$script_id"
desktop_dir="$(xdg-user-dir DESKTOP 2>/dev/null || true)"

if [[ -z "$desktop_dir" ]]; then
  desktop_dir="$HOME/Desktop"
fi

if ! command -v kwriteconfig6 >/dev/null 2>&1; then
  printf 'kwriteconfig6 was not found. Run this installer in SteamOS Desktop Mode.\n' >&2
  exit 127
fi

install -d "$package_dir/contents/code" "$desktop_dir"
install -m 644 "$script_dir/kwin/mtga-steamdeck-fullscreen/metadata.json" "$package_dir/metadata.json"
install -m 644 "$script_dir/kwin/mtga-steamdeck-fullscreen/contents/code/main.js" "$package_dir/contents/code/main.js"
kwriteconfig6 --file kwinrc --group Plugins --key "${script_id}Enabled" true

launcher_path="$script_dir/MTGA-SteamDeck-Fullscreen.sh"
# Escape for the quoted Exec argument, then for the Desktop Entry string, then
# double % so it is not read as a field code.
escaped_launcher="$(printf '%s' "$launcher_path" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g')"
shortcut="$desktop_dir/MTG Arena (fullscreen).desktop"
cat > "$shortcut" <<EOF
[Desktop Entry]
Type=Application
Name=MTG Arena (fullscreen)
Exec=/bin/bash "$escaped_launcher"
Icon=steam_icon_2141910
Terminal=false
Categories=Game;
EOF
chmod +x "$shortcut"

printf 'Installed KWin fullscreen watcher and Desktop shortcut.\n'
printf 'Log out of Desktop Mode and back in before starting Arena with the shortcut.\n'
