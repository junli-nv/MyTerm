#!/usr/bin/env python3
"""Resume a synthetic conversation with the real CLI and a fresh MCP association.
Isolated CODEX_HOME, dummy credentials and loopback-only provider; no model calls.
"""
import datetime
import base64
import fcntl
import http.server
import json
import os
import pathlib
import pty
import re
import select
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import termios
import threading
import time
import uuid

binary = pathlib.Path(sys.argv[1]).resolve() / "Contents/MacOS/MyTerm"
display_check = "--display-check" in sys.argv[2:]
codex = shutil.which("codex")
assert codex, "Codex CLI required"
with tempfile.TemporaryDirectory(prefix="myterm-resume-fixture-") as directory:
    root = pathlib.Path(directory)
    home = root / "codex-home"
    home.mkdir()
    trace = root / "mcp.jsonl"
    helper = root / "fixture-mcp"
    helper.write_text("#!" + sys.executable + "\n" + '''import json, os, sys
for line in sys.stdin:
    request = json.loads(line)
    method = request.get("method")
    with open(''' + repr(str(trace)) + ''', "a") as stream:
        stream.write(json.dumps({"method": method, "association": os.environ.get("MYTERM_CODEX_ASSOCIATION")}) + "\\n")
    if "id" not in request: continue
    if method == "initialize":
        result = {"protocolVersion": "2024-11-05", "capabilities": {"tools": {}}, "serverInfo": {"name": "fixture", "version": "1"}}
    elif method == "tools/list":
        result = {"tools": [{"name": name, "description": "Synthetic fixture", "inputSchema": {"type": "object", "properties": {}}} for name in ["list_sessions", "read_output", "capture_history", "read_history_page", "execute_command", "command_status", "cancel_command", "upload_items", "download_items", "transfer_status", "cancel_transfer"]]}
    else: result = {}
    print(json.dumps({"jsonrpc": "2.0", "id": request["id"], "result": result}), flush=True)
''')
    helper.chmod(0o700)
    thread = str(uuid.uuid4())
    timestamp = datetime.datetime.now(datetime.timezone.utc)
    stamp = timestamp.isoformat().replace("+00:00", "Z")
    sessions = home / "sessions" / timestamp.strftime("%Y/%m/%d")
    sessions.mkdir(parents=True)
    rollout = sessions / ("rollout-" + timestamp.strftime("%Y-%m-%dT%H-%M-%S") + "-" + thread + ".jsonl")
    assistant_text = "Synthetic discussion completed."
    if display_check:
        assistant_text = "\n".join(f"- DISPLAY_ROW_{i:04d} | Synthetic long transcript content for resize replay." for i in range(160)) + "\n\n" + assistant_text
    records = [
        {"timestamp": stamp, "type": "session_meta", "payload": {"id": thread, "timestamp": stamp, "cwd": str(root), "originator": "codex_cli_rs", "cli_version": "0.162.1", "source": "cli", "model_provider": "fixture"}},
        {"timestamp": stamp, "type": "response_item", "payload": {"type": "message", "role": "user", "content": [{"type": "input_text", "text": "Synthetic completed discussion. Do not run commands."}]}},
        {"timestamp": stamp, "type": "response_item", "payload": {"type": "message", "role": "assistant", "content": [{"type": "output_text", "text": assistant_text}]}},
    ]
    records.extend([
        {"timestamp": stamp, "type": "event_msg", "payload": {"type": "user_message", "message": "Synthetic completed discussion. Do not run commands.", "images": [], "local_images": []}},
        {"timestamp": stamp, "type": "event_msg", "payload": {"type": "agent_message", "message": assistant_text}},
    ])
    rollout.write_text("".join(json.dumps(item) + "\n" for item in records))
    requests = []
    class Provider(http.server.BaseHTTPRequestHandler):
        def log_message(self, *_): pass
        def do_GET(self):
            requests.append(("GET", self.path))
            self.send_response(200); self.end_headers(); self.wfile.write(b'{"data":[]}')
        def do_POST(self):
            requests.append(("POST", self.path))
            self.send_response(503); self.end_headers()
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Provider)
    worker = threading.Thread(target=server.serve_forever, daemon=True); worker.start()
    args = json.loads(subprocess.check_output([str(binary), "--smoke-test", "--codex-launch-arguments", str(helper), "--codex-scoped-check", "--codex-resume"], text=True))
    assert args[-2:] == ["resume", "--all"]
    # Explicit ID exercises the same resume operation after the interactive picker.
    args = args[:-2] + ["-c", 'model_provider="fixture"', "-c", 'model="fixture-model"', "-c",
        'model_providers.fixture={name="fixture",base_url="http://127.0.0.1:' + str(server.server_port) + '/v1",env_key="OPENAI_API_KEY",wire_api="responses"}', "resume", thread]
    if display_check:
        # Exercise the user's inline-history path only in this isolated fixture.
        # Production launch arguments do not force this option.
        args.insert(0, "--no-alt-screen")
    env = {key: value for key, value in os.environ.items() if "proxy" not in key.lower()}
    env.update(CODEX_HOME=str(home), OPENAI_API_KEY="synthetic-not-a-key", TERM="xterm-256color", NO_PROXY="127.0.0.1,localhost")
    if display_check: env["TERM_PROGRAM"] = "MyTerm"
    master, slave = pty.openpty()
    rows, columns = (59, 242) if display_check else (40, 120)
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", rows, columns, 0, 0))
    captures = [{"rows": rows, "columns": columns}]
    process = None
    output = bytearray()
    rendered = b""
    history_emitted = False
    try:
        process = subprocess.Popen([codex, *args], stdin=slave, stdout=slave, stderr=slave, cwd=root, env=env, start_new_session=True)
        os.close(slave); slave = -1
        deadline = time.monotonic() + 20
        initialized = False
        while time.monotonic() < deadline and process.poll() is None:
            if select.select([master], [], [], 0.1)[0]:
                try: chunk = os.read(master, 65536)
                except OSError: break
                output.extend(chunk)
                if display_check: captures.append(chunk)
                if b"\x1b[6n" in chunk: os.write(master, b"\x1b[1;1R")
            if trace.exists():
                events = [json.loads(line) for line in trace.read_text().splitlines()]
                if any(event["method"] == "tools/list" for event in events):
                    assert all(event["association"] == "11111111-2222-3333-4444-555555555555" for event in events)
                    initialized = True
            rendered = re.sub(rb"\x1b\[[0-?]*[ -/]*[@-~]", b"", bytes(output))
            # Fullscreen TUI may draw word gaps with cursor positioning rather than
            # literal spaces. Check the unique assistant marker, independent of layout.
            history_emitted = b"Syntheticdiscussioncompleted." in re.sub(rb"\s+", b"", rendered)
            if initialized and history_emitted:
                break
        assert initialized, "Real Codex resume did not initialize the fresh MCP: " + output.decode(errors="replace")[-5000:]
        assert history_emitted, "Saved conversation was not rendered: " + rendered.decode(errors="replace")[-3000:]
        if display_check:
            for height in [57, 59, 57, 59]:
                captures.append({"rows": height, "columns": columns})
                fcntl.ioctl(master, termios.TIOCSWINSZ, struct.pack("HHHH", height, columns, 0, 0))
                os.killpg(process.pid, signal.SIGWINCH)
                until = time.monotonic() + 1.2
                while time.monotonic() < until and process.poll() is None:
                    if select.select([master], [], [], 0.05)[0]:
                        chunk = os.read(master, 65536)
                        captures.append(chunk)
                        if b"\x1b[6n" in chunk: os.write(master, b"\x1b[1;1R")
            assert process.poll() is None, "Real TUI exited during resize"
            events, pending = [], bytearray()
            def flush_capture():
                for part in re.split(rb"(\x1b\[\?2026[hl])", bytes(pending)):
                    for offset in range(0, len(part), 8192):
                        events.append({"data": base64.b64encode(part[offset:offset+8192]).decode()})
                pending.clear()
            for capture in captures:
                if isinstance(capture, bytes): pending.extend(capture)
                else: flush_capture(); events.append(capture)
            flush_capture()
            fixture = root / "display-stream.json"
            fixture.write_text(json.dumps(events))
            print(f"Real CLI display capture: {len(events)} events, {sum(len(item) for item in captures if isinstance(item, bytes))} synthetic PTY bytes", flush=True)
            if os.environ.get("MYTERM_CHECK_SNAPSHOTS"):
                artifacts = pathlib.Path(os.environ["MYTERM_CHECK_SNAPSHOTS"])
                artifacts.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(fixture, artifacts / "synthetic-codex-stream.json")
            subprocess.run([str(binary), "--smoke-test", "--window-controls-check", "--codex-display-fixture", str(fixture)], check=True, timeout=45)
        assert not any(method == "POST" for method, _ in requests), "Resume unexpectedly requested inference"
        print("PASS: real Codex resumes synthetic history and initializes MCP with fresh association; no model requests")
    finally:
        if process and process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try: process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL); process.wait()
        os.close(master)
        if slave >= 0: os.close(slave)
        subprocess.run([codex, "app-server", "daemon", "stop"], env=env,
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
        server.shutdown(); server.server_close()
