#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/两个人的桌角.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp art.js corner.html editor.html "$app/Contents/Resources/"
for arch in arm64 x86_64; do
 xcrun swiftc -module-cache-path "$PWD/build/cache" -target "$arch-apple-macos13.0" main.swift -o "build/$arch"
done
xcrun lipo -create build/arm64 build/x86_64 -output "$app/Contents/MacOS/Corner"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent --norsrc "$app" build/DuoPets-Mac.zip
