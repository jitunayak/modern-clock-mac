#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/Modern Clock.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ROOT/ModernClock.iconset"
swiftc "$ROOT/ModernClockMac.swift" -parse-as-library -o "$APP/Contents/MacOS/ModernClockMac" -framework SwiftUI -framework AppKit
cp "$ROOT/Anurati.otf" "$APP/Contents/Resources/Anurati.otf"
swiftc "$ROOT/make-icon.swift" -o "$ROOT/make-icon" -framework AppKit -framework ImageIO
"$ROOT/make-icon" "$ROOT/ModernClock.iconset/icon_1024x1024.png"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ROOT/ModernClock.iconset/icon_1024x1024.png" --out "$ROOT/ModernClock.iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$ROOT/ModernClock.iconset/icon_1024x1024.png" --out "$ROOT/ModernClock.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ROOT/ModernClock.iconset" -o "$APP/Contents/Resources/ModernClock.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>ModernClockMac</string><key>CFBundleIdentifier</key><string>com.jitunayak.modern-clock</string><key>CFBundleName</key><string>Modern Clock</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleIconFile</key><string>ModernClock.icns</string><key>CFBundleIconName</key><string>ModernClock</string><key>LSUIElement</key><true/></dict></plist>
PLIST
echo "Built: $APP"
