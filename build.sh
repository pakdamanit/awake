#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p Awake.app/Contents/MacOS
mkdir -p Awake.app/Contents/Resources
cp Artwork/Awake.icns Awake.app/Contents/Resources/
swiftc -O -whole-module-optimization -parse-as-library *.swift -o Awake.app/Contents/MacOS/Awake
cat > Awake.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Awake</string>
<key>CFBundleIdentifier</key><string>local.hamed.Dusk</string>
<key>CFBundleIconFile</key><string>Awake.icns</string>
<key>CFBundleName</key><string>Awake</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - Awake.app
