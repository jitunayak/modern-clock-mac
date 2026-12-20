#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/Modern Clock.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc "$ROOT/ModernClockMac.swift" -parse-as-library -o "$APP/Contents/MacOS/ModernClockMac" -framework SwiftUI -framework AppKit
cp "$ROOT/Anurati.otf" "$APP/Contents/Resources/Anurati.otf"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>ModernClockMac</string><key>CFBundleIdentifier</key><string>com.jitunayak.modern-clock</string><key>CFBundleName</key><string>Modern Clock</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
PLIST
echo "Built: $APP"
