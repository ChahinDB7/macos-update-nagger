#!/bin/zsh
# macOS Recommended Update Notifier Removal Script
set -e

BIN_DIR="$HOME/.local/bin"
LAUNCHAGENT_DIR="$HOME/Library/LaunchAgents"
SCRIPT="$BIN_DIR/check_macos_updates.sh"
PLIST="$LAUNCHAGENT_DIR/com.macos.updatecheck.plist"

# Unload and remove LaunchAgent
launchctl bootout gui/$(id -u)/com.macos.updatecheck 2>/dev/null || true
rm -f "$PLIST"

echo "🗑️ Removed LaunchAgent from $LAUNCHAGENT_DIR"

# Remove script
rm -f "$SCRIPT"

echo "🗑️ Removed script from $BIN_DIR"

# Remove cache directory
rm -rf "$HOME/.cache/macos-updatecheck"
echo "🗑️ Removed cache from $HOME/.cache/macos-updatecheck"

echo "✅ macOS Update Notifier fully removed."
