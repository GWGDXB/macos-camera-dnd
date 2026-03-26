#!/usr/bin/env python3
"""
Camera Focus Bridge — Automatically toggle macOS Focus mode when your camera is in use.

When any camera starts streaming (Zoom, Teams, FaceTime, etc.), runs a macOS
Shortcut to activate a Focus mode. When all cameras stop, runs another Shortcut
to deactivate it.

Works with built-in MacBook cameras, external USB cameras (LG UltraFine, etc.),
and any camera managed by macOS CoreMediaIO.

Requirements:
    - macOS 14 (Sonoma) or later
    - Two macOS Shortcuts (e.g., "DND ON" and "DND OFF") that set your Focus mode
    - Python 3.9+

Usage:
    python3 camera_focus_bridge.py
    python3 camera_focus_bridge.py --on-shortcut "Work Focus ON" --off-shortcut "Work Focus OFF"
"""

import argparse
import logging
import subprocess
import sys
import time

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("camera-focus-bridge")

STARTUP_IGNORE_SEC = 10.0


def run_shortcut(name: str) -> bool:
    try:
        result = subprocess.run(
            ["shortcuts", "run", name],
            capture_output=True,
            text=True,
            timeout=15,
        )
        if result.returncode == 0:
            log.info(f"Shortcut '{name}' executed")
            return True
        else:
            log.error(f"Shortcut '{name}' failed: {result.stderr.strip()}")
            return False
    except subprocess.TimeoutExpired:
        log.warning(f"Shortcut '{name}' timed out (may still have worked)")
        return False
    except FileNotFoundError:
        log.error("'shortcuts' command not found — macOS 12+ required")
        return False


def watch_camera(on_shortcut: str, off_shortcut: str):
    start_time = time.time()

    while True:
        try:
            log.info("Watching for camera activity...")
            proc = subprocess.Popen(
                [
                    "/usr/bin/log", "stream",
                    "--predicate",
                    '(process == "UVCAssistant" AND eventMessage CONTAINS "kUVCExtensionEventStartStream") OR '
                    '(process == "UVCAssistant" AND eventMessage CONTAINS "kUVCExtensionEventStopStream") OR '
                    '(process == "appleh13camerad" AND eventMessage CONTAINS "StartStream") OR '
                    '(process == "appleh13camerad" AND eventMessage CONTAINS "StopStream")',
                    "--style", "compact",
                ],
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                text=True,
                bufsize=1,
            )

            active_streams = 0
            for line in proc.stdout:
                line = line.strip()
                if not line or line.startswith("Filtering") or line.startswith("Timestamp"):
                    continue

                if (time.time() - start_time) < STARTUP_IGNORE_SEC:
                    continue

                if "StartStream" in line:
                    active_streams += 1
                    if active_streams == 1:
                        log.info("Camera ON — activating Focus mode")
                        run_shortcut(on_shortcut)
                elif "StopStream" in line:
                    active_streams -= 1
                    if active_streams <= 0:
                        active_streams = 0
                        log.info("Camera OFF — deactivating Focus mode")
                        run_shortcut(off_shortcut)

            proc.wait()
            log.warning(f"Log stream exited (code {proc.returncode})")
        except KeyboardInterrupt:
            log.info("Stopped")
            break
        except Exception as e:
            log.error(f"Error: {e}")

        log.info("Restarting in 5 seconds...")
        time.sleep(5)


def main():
    parser = argparse.ArgumentParser(
        description="Automatically toggle macOS Focus mode when your camera is in use.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  %(prog)s                                          # Uses "DND ON" / "DND OFF"
  %(prog)s --on "Work Focus ON" --off "Work Focus OFF"
  %(prog)s --on "Meeting ON" --off "Meeting OFF"

Setup:
  1. Open Shortcuts.app
  2. Create a shortcut called "DND ON":  Add Action > Set Focus > Do Not Disturb > Turn On
  3. Create a shortcut called "DND OFF": Add Action > Set Focus > Do Not Disturb > Turn Off
  4. Run this script
        """,
    )
    parser.add_argument(
        "--on", dest="on_shortcut", default="DND ON",
        help='Shortcut to run when camera activates (default: "DND ON")',
    )
    parser.add_argument(
        "--off", dest="off_shortcut", default="DND OFF",
        help='Shortcut to run when camera deactivates (default: "DND OFF")',
    )
    args = parser.parse_args()

    if sys.platform != "darwin":
        print("Error: This tool only works on macOS.", file=sys.stderr)
        sys.exit(1)

    log.info(f"Camera Focus Bridge — on: \"{args.on_shortcut}\", off: \"{args.off_shortcut}\"")
    watch_camera(args.on_shortcut, args.off_shortcut)


if __name__ == "__main__":
    main()
