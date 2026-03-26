#!/bin/bash
set -e

# Camera Focus Bridge — Installer
# Installs the bridge and sets up a launchd service for auto-start.

INSTALL_DIR="$HOME/.local/share/camera-focus-bridge"
PLIST_NAME="com.camera-focus-bridge.plist"
PLIST_PATH="$HOME/Library/LaunchAgents/$PLIST_NAME"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Camera Focus Bridge — Installer"
echo "================================"
echo ""

# Check macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo "Error: This tool only works on macOS."
    exit 1
fi

# Check Python 3
if ! command -v python3 &>/dev/null; then
    echo "Error: Python 3 is required. Install it from python.org or via Homebrew."
    exit 1
fi

# Check Shortcuts CLI
if ! command -v shortcuts &>/dev/null; then
    echo "Error: 'shortcuts' command not found. macOS 12 (Monterey) or later required."
    exit 1
fi

# Ask for shortcut names
echo "This tool runs a macOS Shortcut when your camera turns on/off."
echo "You need to create two Shortcuts in the Shortcuts app first."
echo ""
read -p "Shortcut name for Focus ON  [DND ON]:  " ON_SHORTCUT
read -p "Shortcut name for Focus OFF [DND OFF]: " OFF_SHORTCUT
ON_SHORTCUT="${ON_SHORTCUT:-DND ON}"
OFF_SHORTCUT="${OFF_SHORTCUT:-DND OFF}"

# Verify shortcuts exist
echo ""
echo "Checking shortcuts..."
if ! shortcuts list | grep -qF "$ON_SHORTCUT"; then
    echo ""
    echo "Warning: Shortcut \"$ON_SHORTCUT\" not found."
    echo "Create it in Shortcuts.app: + > Add Action > Set Focus > [your focus mode] > Turn On"
    read -p "Continue anyway? [y/N] " CONTINUE
    [[ "$CONTINUE" =~ ^[Yy] ]] || exit 1
fi
if ! shortcuts list | grep -qF "$OFF_SHORTCUT"; then
    echo ""
    echo "Warning: Shortcut \"$OFF_SHORTCUT\" not found."
    echo "Create it in Shortcuts.app: + > Add Action > Set Focus > [your focus mode] > Turn Off"
    read -p "Continue anyway? [y/N] " CONTINUE
    [[ "$CONTINUE" =~ ^[Yy] ]] || exit 1
fi

# Unload existing service
if launchctl list 2>/dev/null | grep -q "camera-focus-bridge"; then
    echo "Stopping existing service..."
    launchctl bootout "gui/$(id -u)/$PLIST_NAME" 2>/dev/null || true
    sleep 1
fi

# Install script
echo "Installing to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/camera_focus_bridge.py" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/camera_focus_bridge.py"

# Create launchd plist
echo "Creating launchd service..."
cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$PLIST_NAME</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/env</string>
        <string>python3</string>
        <string>$INSTALL_DIR/camera_focus_bridge.py</string>
        <string>--on</string>
        <string>$ON_SHORTCUT</string>
        <string>--off</string>
        <string>$OFF_SHORTCUT</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>NetworkState</key>
        <true/>
    </dict>
    <key>ThrottleInterval</key>
    <integer>10</integer>
    <key>StandardOutPath</key>
    <string>$INSTALL_DIR/bridge.log</string>
    <key>StandardErrorPath</key>
    <string>$INSTALL_DIR/bridge.log</string>
</dict>
</plist>
PLIST

# Start service
echo "Starting service..."
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
sleep 2

if launchctl list 2>/dev/null | grep -q "camera-focus-bridge"; then
    echo ""
    echo "Installed successfully!"
    echo ""
    echo "  Status:    running (auto-starts on login)"
    echo "  Logs:      $INSTALL_DIR/bridge.log"
    echo "  Focus ON:  \"$ON_SHORTCUT\""
    echo "  Focus OFF: \"$OFF_SHORTCUT\""
    echo ""
    echo "To uninstall, run: $SCRIPT_DIR/uninstall.sh"
else
    echo ""
    echo "Warning: Service may not have started. Check:"
    echo "  cat $INSTALL_DIR/bridge.log"
fi
