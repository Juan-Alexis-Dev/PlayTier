#!/usr/bin/env bash
# Installs a release build of PlayTier for the current user, so the app
# shows up in the launcher with its name and icon (GNOME, KDE, …).
#
#   flutter build linux --release --dart-define-from-file=config.json
#   linux/packaging/install.sh            # install or update
#   linux/packaging/install.sh --remove   # uninstall
#
# The .desktop file name matches APPLICATION_ID (linux/CMakeLists.txt):
# Wayland uses it to find the window icon.
set -euo pipefail

app_id="com.juanalexisdev.playtier"
root="$(cd "$(dirname "$0")/../.." && pwd)"
bundle="$root/build/linux/x64/release/bundle"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
app_dir="$data/playtier"
desktop_file="$data/applications/$app_id.desktop"
icon_file="$data/icons/hicolor/512x512/apps/$app_id.png"

if [[ "${1:-}" == "--remove" ]]; then
  rm -rf "$app_dir" "$desktop_file" "$icon_file"
  echo "PlayTier removed."
  exit 0
fi

if [[ ! -x "$bundle/playtier" ]]; then
  echo "No release build found. Run first:" >&2
  echo "  flutter build linux --release --dart-define-from-file=config.json" >&2
  exit 1
fi

rm -rf "$app_dir"
mkdir -p "$app_dir" "$(dirname "$desktop_file")" "$(dirname "$icon_file")"
cp -r "$bundle/." "$app_dir/"

# 512 × 512 icon (the master is 1024 × 1024).
if command -v magick >/dev/null; then
  magick "$root/assets/icon/icon.png" -resize 512x512 "$icon_file"
elif command -v convert >/dev/null; then
  convert "$root/assets/icon/icon.png" -resize 512x512 "$icon_file"
else
  cp "$root/assets/icon/icon.png" "$icon_file"
fi

sed "s|^Exec=.*|Exec=$app_dir/playtier|" \
  "$root/linux/packaging/$app_id.desktop" > "$desktop_file"

update-desktop-database "$data/applications" 2>/dev/null || true
gtk-update-icon-cache -q "$data/icons/hicolor" 2>/dev/null || true
echo "PlayTier installed in $app_dir (launcher: $desktop_file)."
