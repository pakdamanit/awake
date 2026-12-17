#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p Dusk.app/Contents/MacOS
swiftc -O -whole-module-optimization -parse-as-library *.swift -o Dusk.app/Contents/MacOS/Dusk
cat > Dusk.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Dusk</string>
<key>CFBundleIdentifier</key><string>local.hamed.Dusk</string>
<key>CFBundleName</key><string>Dusk</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - Dusk.app
