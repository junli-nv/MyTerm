"""Test the real application controller, native CLI and SSH without account or external network."""
import http.server
import json
import os
import pathlib
import shutil
import subprocess
import sys
import threading

app, control = map(pathlib.Path, sys.argv[1:])
root = control.parent.resolve()
home = root / "codex"
home.mkdir(mode=0o700)
requests = []
class Provider(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'{"data":[]}')

    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"]))
        if self.headers.get("Content-Encoding") == "zstd":
            import compression.zstd
            body = compression.zstd.decompress(body)
        requests.append(body)
        n = str(len(requests))
        transcript = b" ".join(requests)
        text = "ACK_START"
        if b"EXTRA_INSTRUCTION" in transcript:
            text = "ACK_EXTRA"
        if b"FIRST_PROBE" in transcript and b"SECOND_PROBE" in transcript:
            text = "ACK_JOBS"
        if b"NODE_BETA" in transcript:
            text = "ACK_ANSWER"
        # The input may contain earlier transfers and the tool catalog includes
        # both directions. Match the latest actual status, regardless of key order.
        for item in reversed(json.loads(body).get("input", [])):
            encoded = json.dumps(item).replace(chr(92), "")
            if "completed_items" not in encoded:
                continue
            if '"state":"failed"' in encoded:
                text = "ACK_FAILURE"
            elif '"operation":"download"' in encoded:
                text = "ACK_DOWNLOAD"
            elif '"operation":"upload"' in encoded:
                text = "ACK_UPLOAD"
            break
        assert b"PRIVATE_TRANSFER_FIXTURE" not in body
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()

        def emit(event, **fields):
            payload = json.dumps(dict(type=event, **fields))
            self.wfile.write(f"event: {event}\ndata: {payload}\n\n".encode())

        item = dict(type="message", role="assistant", id="msg_" + n,
                    content=[dict(type="output_text", text=text)])
        emit("response.created", response=dict(id="resp_" + n))
        emit("response.output_item.done", item=item, output_index=0)
        emit("response.completed", response=dict(id="resp_" + n, status="completed", output=[item]))

with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Provider) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    (home / "config.toml").write_text(f'''model_provider="fixture"
model="gpt-5.4"
check_for_update_on_startup=false
[model_providers.fixture]
name="fixture"
base_url="http://127.0.0.1:{server.server_port}/v1"
wire_api="responses"
request_max_retries=0
stream_max_retries=0
[projects."{home}"]
trust_level="trusted"
''')
    env = dict(HOME=str(home), CODEX_HOME=str(home), TMPDIR=str(root),
               PATH="/usr/bin:/bin:/opt/homebrew/bin", TERM="xterm-256color", LANG="en_US.UTF-8",
               MYTERM_TEST_CODEX=os.environ.get("MYTERM_TEST_CODEX") or shutil.which("codex"),
               MYTERM_TEST_CODEX_DESCRIPTOR=str(home / "bridge.json"))
    try:
        subprocess.run([str(app.resolve() / "Contents/MacOS/MyTerm"), "--smoke-test",
                        "--codex-background-check", str(control)], cwd=home, env=env, check=True, timeout=85)
        assert requests and any(b"NODE_BETA" in body for body in requests)
    finally:
        server.shutdown()
        print("Loopback model requests:", len(requests))
