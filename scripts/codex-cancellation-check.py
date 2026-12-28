#!/usr/bin/env python3
"""Reproduce execution-channel cancellation through the real app bridge and isolated loopback SSH."""
import json
import pathlib
import socket
import subprocess
import sys
import tempfile
import time

app = pathlib.Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory(prefix='myterm-exec-', dir='/tmp') as directory:
    root = pathlib.Path(directory).resolve()
    subprocess.run(['/usr/bin/ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-f', str(root / 'key')], check=True)
    with socket.socket() as sock:
        sock.bind(('127.0.0.1', 0))
        port = sock.getsockname()[1]
    (root / 'config').write_text(f'Port {port}\nListenAddress 127.0.0.1\nHostKey {root}/key\nPidFile {root}/pid\nAuthorizedKeysFile {root}/key.pub\nStrictModes no\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nUsePAM no\nSubsystem sftp /usr/libexec/sftp-server\n')
    server = subprocess.Popen(['/usr/sbin/sshd', '-D', '-e', '-f', str(root / 'config')], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    master = None
    try:
        time.sleep(0.3)
        assert server.poll() is None, 'Fixture sshd failed'
        master = subprocess.Popen(['/usr/bin/ssh', '-F', '/dev/null', '-M', '-N', '-S', str(root / 'control'), '-i', str(root / 'key'), '-p', str(port), '-o', 'StrictHostKeyChecking=no', '-o', 'UserKnownHostsFile=/dev/null', '-o', 'BatchMode=yes', '127.0.0.1'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        deadline = time.monotonic() + 5
        while not (root / 'control').exists() and master.poll() is None and time.monotonic() < deadline:
            time.sleep(0.05)
        assert (root / 'control').exists(), 'Fixture multiplexed connection failed'
        subprocess.run([sys.executable, str(pathlib.Path(__file__).with_name('codex-background-check.py')),
                        str(app), str(root / 'control')], check=True, timeout=95)
        subprocess.run([str(app / 'Contents/MacOS/MyTerm'), '--smoke-test', '--codex-cancellation-check', str(root / 'control')], check=True, timeout=40)
        assert master.poll() is None, 'Cancellation or late remote write terminated the shared SSH master'
        response = subprocess.check_output(['/usr/bin/ssh', '-F', '/dev/null', '-T', '-S', str(root/'control'), '-o', 'ControlMaster=no', '-o', 'ProxyCommand=/usr/bin/false', '--', '127.0.0.1', 'printf master-still-usable'], timeout=5)
        assert response == b'master-still-usable', response
        print('PASS: shared SSH remains alive and usable after cancelled remote jobs finish')
    finally:
        for process in (master, server):
            if process is not None and process.poll() is None:
                process.terminate()
                try: process.wait(timeout=3)
                except subprocess.TimeoutExpired: process.kill(); process.wait(timeout=3)
