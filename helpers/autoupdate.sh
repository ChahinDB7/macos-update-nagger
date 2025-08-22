#!/bin/zsh
# macOS Recommended Update Notifier Auto-Updater
set -e

SCRIPT_SRC="$(cd "$(dirname "$0")" && cd .. && pwd)"
SCRIPT_PATH="$SCRIPT_SRC/check_macos_updates.sh"
PLIST_PATH="$SCRIPT_SRC/com.macos.updatecheck.plist"

BIN_DIR="$HOME/.local/bin"
LAUNCHAGENT_DIR="$HOME/Library/LaunchAgents"

# Update script
cp "$SCRIPT_PATH" "$BIN_DIR/"
chmod 755 "$BIN_DIR/check_macos_updates.sh"
xattr -d com.apple.quarantine "$BIN_DIR/check_macos_updates.sh" 2>/dev/null || true

echo "✅ Script updated in $BIN_DIR/check_macos_updates.sh"

# Update LaunchAgent
cp "$PLIST_PATH" "$LAUNCHAGENT_DIR/"
chmod 644 "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"
chown "$USER":staff "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"

echo "✅ LaunchAgent updated in $LAUNCHAGENT_DIR/com.macos.updatecheck.plist"

# Reload into launchd
launchctl bootout gui/$(id -u)/com.macos.updatecheck 2>/dev/null || true
launchctl bootstrap gui/$(id -u) "$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"
launchctl enable gui/$(id -u)/com.macos.updatecheck
launchctl kickstart -k gui/$(id -u)/com.macos.updatecheck

echo "🔄 Update Notifier reloaded with latest changes!"
