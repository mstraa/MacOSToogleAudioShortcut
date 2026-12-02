#!/bin/bash
# Compile ToggleAudio.app. Usage : ./build.sh            -> build/ToggleAudio.app
#                                  ./build.sh --install  -> copie dans /Applications et lance
set -euo pipefail
cd "$(dirname "$0")"

APP=ToggleAudio
OUT="build/$APP.app"
ARCH="$(uname -m)"   # arm64 ou x86_64

command -v swiftc >/dev/null || { echo "swiftc introuvable : lance 'xcode-select --install'"; exit 1; }

rm -rf build
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"

echo "→ Compilation ($ARCH)…"
swiftc -O -target "$ARCH-apple-macos12.0" \
  -framework AppKit -framework CoreAudio -framework Carbon -framework ServiceManagement \
  -o "$OUT/Contents/MacOS/$APP" Sources/*.swift

cp Info.plist "$OUT/Contents/Info.plist"
codesign --force --sign - "$OUT" >/dev/null
echo "✓ $OUT"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x "$APP" 2>/dev/null || true
  sleep 0.5
  rm -rf "/Applications/$APP.app"
  cp -R "$OUT" /Applications/
  open "/Applications/$APP.app"
  echo "✓ Installé dans /Applications et lancé (icône ⇄ dans la barre de menus)"
fi
