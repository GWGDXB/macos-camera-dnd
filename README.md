# Camera Focus Bridge

Automatically activate a macOS Focus mode (Do Not Disturb, Work, etc.) when your camera turns on — and deactivate it when the camera turns off.

No apps to install. No dependencies. Just Python 3 and two macOS Shortcuts.

## How it works

The bridge monitors the macOS system log for camera start/stop events. When any app (Zoom, Teams, FaceTime, Google Meet, etc.) activates a camera, it runs a macOS Shortcut that enables your chosen Focus mode. When the camera stops, it runs another Shortcut to disable it.

Works with:
- Built-in MacBook cameras
- External USB cameras (LG UltraFine, Logitech, etc.)
- Any camera managed by macOS CoreMediaIO

## Requirements

- macOS 14 (Sonoma) or later
- Python 3.9+ (pre-installed on macOS)

## Setup

### 1. Create two Shortcuts

Open **Shortcuts.app** and create two shortcuts:

**"DND ON":**
1. Click **+** to create a new shortcut
2. Name it `DND ON`
3. Add Action → search **"Set Focus"** → select it
4. Set to **Do Not Disturb** → **Turn On**

**"DND OFF":**
1. Click **+** to create a new shortcut
2. Name it `DND OFF`
3. Add Action → search **"Set Focus"** → select it
4. Set to **Do Not Disturb** → **Turn Off**

> You can use any Focus mode (Work, Personal, etc.) — just name your Shortcuts accordingly.

### 2. Install

```bash
git clone https://github.com/yourusername/camera-focus-bridge.git
cd camera-focus-bridge
chmod +x install.sh uninstall.sh
./install.sh
```

The installer will:
- Ask for your Shortcut names (defaults to "DND ON" / "DND OFF")
- Install the bridge to `~/.local/share/camera-focus-bridge/`
- Set up a launchd service that auto-starts on login

### 3. Test

Open **Photo Booth** or start a video call. Your Focus mode should activate within a few seconds. Close the app — Focus mode deactivates.

## Usage

### Run manually (without installing)

```bash
python3 camera_focus_bridge.py
python3 camera_focus_bridge.py --on "Work Focus ON" --off "Work Focus OFF"
```

### Check logs

```bash
cat ~/.local/share/camera-focus-bridge/bridge.log
```

### Uninstall

```bash
./uninstall.sh
```

## How it works (technical)

macOS logs camera stream events through `UVCAssistant` (USB cameras) and `appleh13camerad` (built-in Apple Silicon cameras). The bridge uses `/usr/bin/log stream` with a predicate filter to watch for `StartStream` and `StopStream` events in real-time. When a transition is detected, it runs the configured Shortcut via the `shortcuts` CLI.

The bridge tracks active stream count, so if multiple apps use the camera simultaneously, Focus mode stays on until the last one releases it.

A 10-second startup delay prevents false triggers from log replay when the service starts.

## License

MIT
