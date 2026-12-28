#!/usr/bin/env python3
"""Validate production launch arguments with real Codex TOML parsing and MCP startup.
No model request, terminal history read, credential output or config write.
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import uuid

app = pathlib.Path(sys.argv[1]).resolve()
binary = app / "Contents/MacOS/MyTerm"
codex = shutil.which(os.environ.get("MYTERM_TEST_CODEX", "codex"))
if not codex:
    raise SystemExit("Codex CLI is required for the release MCP launch check")
with tempfile.TemporaryDirectory(prefix="myterm-codex-launch-") as directory:
    thread = str(uuid.uuid4())
    resumed = json.loads(subprocess.check_output([str(binary), "--smoke-test", "--codex-launch-arguments", str(binary), "--codex-scoped-check", "--codex-thread-id", thread, "--codex-project-directory", directory], text=True))
    assert resumed[-2:] == ["resume", thread] and "--all" not in resumed, "Resume must use the selected thread without the removed legacy picker"
    subprocess.run([codex, *resumed, "--help"], stdout=subprocess.DEVNULL, check=True, timeout=15)
    alias = pathlib.Path(directory) / 'My Term "quoted" 中文' / "MyTerm"
    alias.parent.mkdir()
    alias.symlink_to(binary)
    for path, local in [(binary, False), (alias, False), (alias, True)]:
        args = json.loads(subprocess.check_output([str(binary), "--smoke-test", "--codex-launch-arguments", str(path), "--codex-scoped-check", *(["--codex-local-work"] if local else [])], text=True))
        overrides = []
        for index, value in enumerate(args):
            if value == "-c":
                overrides.extend(["-c", args[index + 1]])
        parsed = json.loads(subprocess.check_output([codex, *overrides, "mcp", "get", "myterm", "--json"], text=True, timeout=15))
        if local:
            assert args[args.index("--sandbox") + 1] == "workspace-write"
            assert args[args.index("--ask-for-approval") + 1] == "on-request"
            assert parsed["enabled"] is False, "Standalone local Codex still requires MyTerm MCP"
            continue
        transport = parsed["transport"]
        assert transport["env"]["MYTERM_CODEX_ASSOCIATION"] == "11111111-2222-3333-4444-555555555555", "Codex lost the association environment"
        assert transport["command"] == str(path), "Codex parsed an incorrect executable path"
        requests = [
            {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "fixture", "version": "1"}}},
            {"jsonrpc": "2.0", "id": 2, "method": "tools/list"},
        ]
        result = subprocess.run([transport["command"], *transport["args"]],
                                input="".join(json.dumps(r) + "\n" for r in requests),
                                capture_output=True, text=True, timeout=10, check=True)
        replies = [json.loads(line) for line in result.stdout.splitlines()]
        assert replies[0]["result"]["serverInfo"]["name"] == "MyTerm"
        assert {t["name"] for t in replies[1]["result"]["tools"]} == {"list_sessions", "read_output", "capture_history", "read_history_page", "execute_command", "command_status", "ask_user", "discard_output", "cancel_command", "upload_items", "download_items", "transfer_status", "cancel_transfer"}
print("PASS: production arguments parsed by real Codex; executable path round trip and MCP startup (including spaces, quotes and Unicode)")
