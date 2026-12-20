#!/usr/bin/env python3
"""Temporary key rejection and password SSH server; never reads or changes any real user's password."""
import os
import socket
import subprocess
import tempfile
import threading
from pathlib import Path
import paramiko

root = Path(__file__).resolve().parents[1]
key = paramiko.RSAKey.generate(2048)
class Server(paramiko.ServerInterface):
    def __init__(self, password):
        self.password = password
        self.attempts = []
        self.command = threading.Event()
    def get_allowed_auths(self, username):
        return 'publickey,password'
    def check_auth_publickey(self, username, key):
        self.attempts.append('key')
        return paramiko.AUTH_FAILED
    def check_auth_password(self, username, password):
        self.attempts.append('password')
        return paramiko.AUTH_SUCCESSFUL if username == 'fixture' and password == self.password else paramiko.AUTH_FAILED
    def check_channel_request(self, kind, chanid):
        return paramiko.OPEN_SUCCEEDED if kind == 'session' else paramiko.OPEN_FAILED_ADMINISTRATIVELY_PROHIBITED
    def check_channel_exec_request(self, channel, command):
        self.command.set()
        return True

with tempfile.TemporaryDirectory(prefix='myterm-password-', dir='/tmp') as directory, socket.socket() as listener:
    listener.bind(('127.0.0.1', 0)); listener.listen(4); listener.settimeout(30)
    port = listener.getsockname()[1]
    known = Path(directory) / 'known_hosts'
    known.write_text(f'[127.0.0.1]:{port} {key.get_name()} {key.get_base64()}\n')
    subprocess.run(['/usr/bin/ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-f', str(Path(directory) / 'rejected')], check=True)
    (Path(directory) / 'client.conf').write_text('Host *\n    PreferredAuthentications publickey\n    IdentityAgent none\n')
    failures = []
    def serve():
        try:
            for phase in range(8):
                client, _ = listener.accept()
                with paramiko.Transport(client) as transport:
                    transport.add_server_key(key)
                    server = Server('fixture-before' if phase % 4 < 2 else 'fixture-after')
                    transport.start_server(server=server)
                    channel = transport.accept(20)
                    assert channel and server.command.wait(20)
                    expected = ([] if phase < 4 else ['key']) + ['password'] * (2 if phase % 4 == 2 else 1)
                    assert server.attempts == expected, (phase, server.attempts)
                    channel.sendall(b'fixture-ok\n')
                    channel.send_exit_status(0); channel.shutdown_write()
                    channel.close()
        except Exception as error:
            failures.append(error)
    worker = threading.Thread(target=serve, daemon=True); worker.start()
    configuration = os.environ.get('MYTERM_TEST_CONFIGURATION', 'debug')
    if configuration not in ('debug', 'release'): raise ValueError('Invalid build configuration')
    checks = next((root / '.build').glob(f'*/{configuration}/MyTermChecks'))
    app = Path(os.environ.get('MYTERM_TEST_APP', str(root / 'dist/MyTerm.app')))
    subprocess.run([str(checks), '--password-integration', str(port), str(known), str(app / 'Contents/MacOS/MyTerm')], check=True, timeout=90)
    worker.join(3)
    if failures: raise failures[0]
    assert not worker.is_alive()
    print('PASS: password-only and automatic key rejection, credential rotation, subsequent reuse')
