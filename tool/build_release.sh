#!/usr/bin/env bash
# Builds the release packages that run on Linux hosts, into dist/:
#   PlayTier-<version>-android.apk
#   PlayTier-<version>-linux-x64.tar.gz
#   PlayTier-<version>-x86_64.AppImage   (only if appimagetool is found)
# plus SHA256SUMS.txt. Windows: tool/build_windows.ps1 on a Windows PC.
#
#   tool/build_release.sh                 # Android + Linux
#   tool/build_release.sh android         # only the APK
#   tool/build_release.sh linux           # only tar.gz (+ AppImage)
#
# Needs config.json (Spotify keys are compiled in) and, for a signed APK,
# android/key.properties (see android/key.properties.example).
# AppImage: put appimagetool on PATH or set APPIMAGETOOL=/path/to/it
# (https://github.com/AppImage/appimagetool/releases).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

target="${1:-all}"
app_id="com.juanalexisdev.playtier"
version="$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)"
dist="$root/dist"
defines=(--dart-define-from-file=config.json)

if [[ ! -f config.json ]]; then
  echo "config.json not found: copy config.example.json and fill it in." >&2
  exit 1
fi
mkdir -p "$dist"

icon_512() { # <source png> <destination png>
  if command -v magick >/dev/null; then
    magick "$1" -resize 512x512 "$2"
  elif command -v convert >/dev/null; then
    convert "$1" -resize 512x512 "$2"
  else
    cp "$1" "$2"
  fi
}

build_android() {
  if [[ ! -f android/key.properties ]]; then
    echo "WARNING: android/key.properties not found, the APK is signed" \
      "with the debug key (only for testing)." >&2
  fi
  flutter build apk --release "${defines[@]}"
  cp build/app/outputs/flutter-apk/app-release.apk \
    "$dist/PlayTier-$version-android.apk"
}

build_linux() {
  flutter build linux --release "${defines[@]}"
  local bundle="build/linux/x64/release/bundle"
  local name="PlayTier-$version-linux-x64"
  local stage="build/package/$name"

  # tar.gz: bundle + .desktop + icon + install.sh
  rm -rf "$stage" && mkdir -p "$stage"
  cp -r "$bundle/." "$stage/"
  cp "linux/packaging/$app_id.desktop" linux/packaging/install.sh "$stage/"
  icon_512 assets/icon/icon.png "$stage/$app_id.png"
  tar -C build/package -czf "$dist/$name.tar.gz" "$name"

  # AppImage: optional
  local tool="${APPIMAGETOOL:-$(command -v appimagetool || true)}"
  if [[ -z "$tool" ]]; then
    echo "appimagetool not found: skipping the AppImage." >&2
    return
  fi
  local appdir="build/package/PlayTier.AppDir"
  rm -rf "$appdir" && mkdir -p "$appdir/usr/bin"
  cp -r "$bundle/." "$appdir/usr/bin/"
  cp "linux/packaging/$app_id.desktop" "$appdir/"
  icon_512 assets/icon/icon.png "$appdir/$app_id.png"
  cat > "$appdir/AppRun" <<'APPRUN'
#!/bin/sh
here="$(dirname "$(readlink -f "$0")")"
exec "$here/usr/bin/playtier" "$@"
APPRUN
  chmod +x "$appdir/AppRun"
  ARCH=x86_64 "$tool" --no-appstream "$appdir" \
    "$dist/PlayTier-$version-x86_64.AppImage"
}

case "$target" in
  android) build_android ;;
  linux) build_linux ;;
  all) build_android && build_linux ;;
  *) echo "Usage: $0 [all|android|linux]" >&2; exit 1 ;;
esac

(cd "$dist" && sha256sum PlayTier-"$version"-* > SHA256SUMS.txt)
echo
echo "Packages in dist/:"
ls -lh "$dist"
