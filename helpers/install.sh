#!/bin/zsh
# macOS Recommended Update Notifier Installer
set -e

SCRIPT_SRC="$(cd "$(dirname "$0")" && cd .. && pwd)"
SCRIPT_PATH="$SCRIPT_SRC/check_macos_updates.sh"
PLIST_PATH="$SCRIPT_SRC/com.macos.updatecheck.plist"

BIN_DIR="$HOME/.local/bin"
LAUNCHAGENT_DIR="$HOME/Library/LaunchAgents"

# 1. Install script
mkdir -p "$BIN_DIR"
cp "$SCRIPT_PATH" "$BIN_DIR/"
chmod 755 "$BIN_DIR/check_macos_updates.sh"
xattr -d com.apple.quarantine "$BIN_DIR/check_macos_updates.sh" 2>/dev/null || true

echo "✅ Script installed to $BIN_DIR/check_macos_updates.sh"

# 2. Install LaunchAgent
mkdir -p "$LAUNCHAGENT_DIR"
cp "$PLIST_PATH" "$LAUNCHAGENT_DIR/"
chmod 644 "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"
chown "$USER":staff "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"

echo "✅ LaunchAgent installed to $LAUNCHAGENT_DIR/com.macos.updatecheck.plist"

# 3. Load into launchd
launchctl bootout gui/$(id -u)/com.macos.updatecheck 2>/dev/null || true
launchctl bootstrap gui/$(id -u) "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"
launchctl enable gui/$(id -u)/com.macos.updatecheck
launchctl kickstart -k gui/$(id -u)/com.macos.updatecheck

echo "🚀 Update Notifier loaded and enabled!"
echo "💡 To change snooze time, edit SNOOZE_SECONDS in $BIN_DIR/check_macos_updates.sh"
