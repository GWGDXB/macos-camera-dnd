#!/bin/bash
set -e

INSTALL_DIR="$HOME/.local/share/camera-focus-bridge"
PLIST_NAME="com.camera-focus-bridge.plist"
PLIST_PATH="$HOME/Library/LaunchAgents/$PLIST_NAME"

echo "Camera Focus Bridge — Uninstaller"
echo "==================================="
echo ""

# Stop service
if launchctl list 2>/dev/null | grep -q "camera-focus-bridge"; then
    echo "Stopping service..."
    launchctl bootout "gui/$(id -u)/$PLIST_NAME" 2>/dev/null || true
    sleep 1
fi

# Remove files
[ -f "$PLIST_PATH" ] && rm "$PLIST_PATH" && echo "Removed launchd plist"
[ -d "$INSTALL_DIR" ] && rm -rf "$INSTALL_DIR" && echo "Removed $INSTALL_DIR"

echo ""
echo "Uninstalled. Your Shortcuts (\"DND ON\"/\"DND OFF\") were not removed."
