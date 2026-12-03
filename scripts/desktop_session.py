"""Read GUI-test availability without changing the desktop or printing user data."""
import plistlib
import subprocess


def desktop_block_reason():
    try:
        snapshot = plistlib.loads(subprocess.check_output(
            ["/usr/sbin/ioreg", "-n", "Root", "-d", "1", "-a"], timeout=5))
    except (OSError, subprocess.SubprocessError, plistlib.InvalidFileException):
        return "Cannot determine macOS desktop session state"

    def console_sessions(value):
        if isinstance(value, dict):
            if value.get("kCGSSessionOnConsoleKey") is True:
                yield value
            for item in value.values():
                yield from console_sessions(item)
        elif isinstance(value, list):
            for item in value:
                yield from console_sessions(item)

    sessions = list(console_sessions(snapshot))
    if not sessions:
        return "No macOS console desktop session is available"
    if any(item.get("CGSSessionScreenIsLocked") for item in sessions):
        return "macOS desktop session is locked; unlock it before GUI checks"
    if not any(item.get("kCGSessionLoginDoneKey", False) for item in sessions):
        return "macOS console desktop is not logged in"
    return None
