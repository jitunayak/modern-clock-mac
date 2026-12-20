#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
"$ROOT/build-modern-clock.sh"
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/Modern Clock.app"
ditto "$ROOT/Modern Clock.app" "$HOME/Applications/Modern Clock.app"

AGENT="$HOME/Library/LaunchAgents/com.jitunayak.modern-clock.plist"
mkdir -p "$(dirname "$AGENT")"
cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.jitunayak.modern-clock</string>
  <key>ProgramArguments</key><array><string>$HOME/Applications/Modern Clock.app/Contents/MacOS/ModernClockMac</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
PLIST

launchctl bootout "gui/$(id -u)" "$AGENT" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$AGENT" 2>/dev/null || true
open "$HOME/Applications/Modern Clock.app"
echo "Installed to $HOME/Applications/Modern Clock.app"
