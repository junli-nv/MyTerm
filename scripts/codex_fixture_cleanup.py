"""Bounded cleanup for an owned fixture started with start_new_session=True."""
import os
import signal
import subprocess


def stop_fixture(process):
    if process is None or process.poll() is not None:
        return
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass  # The owned child may have exited between poll and signalling.
    except PermissionError:
        # A disappearing process group can reject a group signal on macOS.
        # Fall back only to our Popen child, never another session/group.
        if process.poll() is None:
            process.terminate()
    try:
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        if process.poll() is None:
            try:
                process.kill()
            except ProcessLookupError:
                pass
        # Reap even if it exited during the signal; an unreaped/live fixture
        # must fail validation rather than silently being left behind.
        process.wait(timeout=5)
