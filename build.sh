#!/bin/sh
# Builds build/deskhours.app (Apple silicon + Intel) and build/deskhours.zip.
# Usage: ./build.sh <version>, for example ./build.sh 1.0.0
set -eu

VERSION="${1:?usage: ./build.sh <version>}"
APP=build/deskhours.app

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/AppIcon.iconset

for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos13" deskhours.swift -o "build/deskhours-$arch"
done
lipo -create build/deskhours-arm64 build/deskhours-x86_64 -output "$APP/Contents/MacOS/deskhours"

swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>io.github.maverickamit.deskhours</string>
  <key>CFBundleName</key><string>deskhours</string>
  <key>CFBundleExecutable</key><string>deskhours</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

codesign --force --sign - "$APP"
ditto -c -k --keepParent "$APP" build/deskhours.zip
echo "Built $APP and build/deskhours.zip ($VERSION)"
