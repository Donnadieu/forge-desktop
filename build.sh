#!/bin/bash
# Builds build/app.noindex/Forge.app with swiftc (no Xcode project needed).
#   ./build.sh            optimized build
#   FORGE_FAST_BUILD=1    unoptimized, much faster to compile (pull request checks)
#   FORGE_MODULE_CACHE=   a folder CI keeps Apple's prebuilt framework modules in between runs
#   FORGE_BUILD_CACHE=    with FORGE_FAST_BUILD=1: incremental, compiled files kept there (see below)
#   ./build.sh --package  also notarizes and makes build/Forge.zip (the updater's download) and build/Forge.dmg
#   ./build.sh --install  also installs it as /Applications/Forge.app
# Release signing (see .env.example): Developer ID + hardened runtime when an identity is on this Mac,
# ad hoc otherwise. Nothing about the signer is written in this repo.
set -euo pipefail
cd "$(dirname "$0")"
APP=build/app.noindex/Forge.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
OPT=(-O)
[ "${FORGE_FAST_BUILD:-0}" = 1 ] && OPT=(-Onone -wmo -num-threads "$(sysctl -n hw.ncpu)")
[ -n "${FORGE_MODULE_CACHE:-}" ] && OPT+=(-module-cache-path "$FORGE_MODULE_CACHE")
SOURCES=()
while IFS= read -r f; do SOURCES+=("$PWD/$f"); done < <(find Sources -name '*.swift' | sort)
OUT="$APP/Contents/MacOS/Forge"
# FORGE_BUILD_CACHE=<dir> (with FORGE_FAST_BUILD=1: the gate's build, on the Mac and in CI): unoptimized and
# incremental, one object per source file kept in <dir>, so a change recompiles only the files it touched and what
# depends on them (seconds, not 1.5 to 2.5 minutes). File contents are hashed: a fresh checkout's new file times
# don't count as changes. Releases never set it.
if [ "${FORGE_FAST_BUILD:-0}" = 1 ] && [ -n "${FORGE_BUILD_CACHE:-}" ]; then
  mkdir -p "$FORGE_BUILD_CACHE/o"
  /usr/bin/python3 - "$FORGE_BUILD_CACHE" "${SOURCES[@]}" <<'PY'
import json, sys
d, files = sys.argv[1], sys.argv[2:]
m = {"": {"swift-dependencies": f"{d}/o/master.swiftdeps"}}
for f in files:
    # Sources/ has subfolders: the path, not the bare name, keeps two files of the same name apart.
    b = f.split("/Sources/", 1)[-1][:-6].replace("/", "_")
    m[f] = {k: f"{d}/o/{b}.{e}" for k, e in (("object", "o"), ("swift-dependencies", "swiftdeps"), ("dependencies", "d"))}
json.dump(m, open(f"{d}/output-file-map.json", "w"))
PY
  OPT=(-Onone -incremental -enable-incremental-file-hashing -j "$(sysctl -n hw.ncpu)" -output-file-map "$FORGE_BUILD_CACHE/output-file-map.json")
  [ -n "${FORGE_MODULE_CACHE:-}" ] && OPT+=(-module-cache-path "$FORGE_MODULE_CACHE")
  OUT="$FORGE_BUILD_CACHE/Forge"
fi
T0=$(date +%s)
swiftc "${OPT[@]}" -parse-as-library -target arm64-apple-macosx14.0 -swift-version 5 \
  -framework SwiftUI -framework AppKit -framework Security \
  "${SOURCES[@]}" -o "$OUT"
echo "compiled in $(($(date +%s) - T0)) s"
[ "$OUT" = "$APP/Contents/MacOS/Forge" ] || cp "$OUT" "$APP/Contents/MacOS/Forge"
VERSION=$(tr -d ' \n' < VERSION)
# Where the in-app updater looks for releases: this clone's GitHub repo unless FORGE_UPDATE_REPO says.
UPDATE_REPO="${FORGE_UPDATE_REPO:-$(git remote get-url origin 2>/dev/null | sed -E 's#^(https://github.com/|git@github.com:)##; s#\.git$##')}"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Forge</string>
  <key>CFBundleDisplayName</key><string>Forge</string>
  <key>CFBundleIdentifier</key><string>ai.forjado.forge</string>
  <key>CFBundleExecutable</key><string>Forge</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>ForgeUpdateRepo</key><string>$UPDATE_REPO</string>
</dict></plist>
PLIST
cp LICENSE NOTICE "$APP/Contents/Resources/"
cp -R Resources/Fonts "$APP/Contents/Resources/Fonts"
# The app icon (Finder, Dock, Stage Manager, About): PNGs exported from the Claude Design SVGs in Resources/AppIcon.
# 64 to 1024 px only: the 16 and 32 px art is bigger than macOS 26's icon grid, so macOS draws it on a light plate.
# `Forge --icon-check` (selftest, package-app.sh) checks it and what macOS draws for it (see AppIcon.swift).
iconutil -c icns Resources/AppIcon/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
tools/bundle-engine.sh "$APP/Contents/Resources/engine"
tools/sign-app.sh "$APP"
echo "built $APP ($VERSION)"
case "${1:-}" in
  --package) tools/package-app.sh "$APP" ;;
  --install) tools/package-app.sh "$APP" && tools/install-app.sh "$APP" ;;
esac
