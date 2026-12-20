"""Isolated SSH server that disconnects after the first public-key offer."""
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

import paramiko

key = paramiko.RSAKey.generate(2048)
attempts = []
failures = []


class Fixture(paramiko.ServerInterface):
    def __init__(self, transport):
        self.transport = transport
        self.shell = threading.Event()

    def get_allowed_auths(self, username):
        return 'publickey,password'

    def check_auth_publickey(self, username, offered):
        attempts.append('publickey')
        message = paramiko.Message()
        message.add_byte(paramiko.common.cMSG_DISCONNECT)
        message.add_int(2)
        message.add_string('Too many authentication failures')
        message.add_string('')
        self.transport._send_message(message)
        return paramiko.AUTH_FAILED

    def check_auth_password(self, username, password):
        attempts.append('password')
        if username == 'fixture' and password == 'fixture-only':
            return paramiko.AUTH_SUCCESSFUL
        return paramiko.AUTH_FAILED

    def check_channel_request(self, kind, chanid):
        return paramiko.OPEN_SUCCEEDED if kind == 'session' else paramiko.OPEN_FAILED_ADMINISTRATIVELY_PROHIBITED

    def check_channel_pty_request(self, *args):
        return True

    def check_channel_shell_request(self, channel):
        self.shell.set()
        return True


def serve(listener):
    try:
        for index in range(4):
            client, _ = listener.accept()
            with paramiko.Transport(client) as transport:
                transport.add_server_key(key)
                server = Fixture(transport)
                transport.start_server(server=server)
                channel = transport.accept(8)
                if index % 2:
                    assert channel and server.shell.wait(3)
                    channel.sendall(b'FALLBACK_OK\r\n')
                    time.sleep(0.3)
                else:
                    assert channel is None
    except Exception as error:
        failures.append(error)


with socket.socket() as listener:
    listener.bind(('127.0.0.1', 0))
    listener.listen(4)
    listener.settimeout(15)
    worker = threading.Thread(target=serve, args=(listener,), daemon=True)
    worker.start()
    binary = Path(sys.argv[1]).resolve() / 'Contents/MacOS/MyTerm'
    result = subprocess.run([str(binary), '--smoke-test', '--ssh-fallback-check', str(listener.getsockname()[1])], timeout=35)
    if result.returncode == 0:
        worker.join(5)
    if failures:
        raise failures[0]
    assert attempts == ['publickey', 'password'] * 2, attempts
    result.check_returncode()
    assert not worker.is_alive()
