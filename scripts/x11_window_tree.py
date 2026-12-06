"""Read a complete X11 tree; disappearing windows are not absence evidence."""
import re
import subprocess
import sys


def read_window_tree(executable, environment):
    command = [str(executable), '-root', '-tree']
    result = subprocess.run(command, env=environment, text=True, capture_output=True, timeout=5)
    if result.returncode == 0:
        return result.stdout
    codes = re.findall(r'^X Error: (\d+):', result.stderr, flags=re.MULTILINE)
    if result.returncode == 1 and codes and all(code in {'3', '9'} for code in codes):
        print('RETRY: incomplete X11 tree (BadWindow/BadDrawable)', file=sys.stderr, flush=True)
        return None
    sys.stderr.write(result.stderr)
    raise subprocess.CalledProcessError(result.returncode, command, output=result.stdout, stderr=result.stderr)
