# Codex integration

[简体中文](CODEX-INTEGRATION.md) · English · [README](../README.en.md)

For first-time setup, follow the [macOS installation steps](../README.en.md#install-and-build) for Homebrew/Codex CLI installation and the first MyTerm launch.

This guide describes MyTerm's implementation. See the [release history](../CHANGELOG.en.md) for version changes. For SSH analysis, command execution is selected by default and authorized on startup confirmation, using the configured approval mode. Uncheck it for read-only access.

The connection window uses a vertical sidebar: **Codex Configuration** contains the executable, proxy, login and external MCP settings; **SSH Session Access** starts SSH analysis; **Local Work** chooses a directory and starts local Codex directly. The window is resizable and its content scrolls.

| Purpose | Local Work | SSH Session Access |
| --- | --- | --- |
| Startup selection | Working directory, default home | An open SSH session |
| MyTerm MCP | Disabled for this launch; no registration needed | Automatically configured to read the selected session |
| Execution and approval | Codex native tools, workspace-write / on-request | MyTerm independent SSH channel and session authorization |
| Command size and timeout | Managed by Codex | Defaults: 4096 bytes, 60 seconds, 1 MiB output; configurable |
| Codex network proxy | Reuses Codex Configuration | Reuses the same configuration, independent of SSH proxy |

The default Codex executable is `/opt/homebrew/bin/codex`; saved custom paths are preserved.

### SSH and conversations

Choose the SSH target first, then a conversation. This SSH’s conversations is the initial filter, ordered by last opened; switch to All conversations and search by name when needed. Nothing resumes automatically. Changing SSH preserves an explicitly chosen conversation, reveals it in All conversations if necessary, and shows the target change. Disconnected SSH targets cannot launch and are never silently replaced.

New conversation pre-fills the selected SSH name and allows editing. Duplicate names receive ` · 2`, ` · 3`, and so on, within a 100-character limit. The launch page offers Create and start. Create conversation in management creates only a record, without launching Codex or recording an SSH association. New conversations do not inherit another chat’s history.

Conversation management offers search, SSH filtering, creation, renaming, refresh and record removal. Renaming updates native Codex titles and open MyTerm tab labels. Refresh leaves last-opened dates unchanged. Browsing management does not change the launch selection; Use conversation explicitly brings it back. Removal requires confirmation, defaults to Cancel and removes only the MyTerm entry, preserving Codex history, work files and other conversations. Close an open conversation tab first. Group/folder controls are removed; legacy organizational data and directories remain intact without requiring manual organization.

SSH usage is recorded by saved-server ID, so a reconnected terminal tab still finds its conversations. Associations update only after successful launch. One conversation can be used sequentially on several SSH targets and remains discoverable under each; the same conversation cannot open concurrently in multiple MyTerm tabs. Different conversations can run in parallel. Cross-target continuation shows the previous and current SSH while preserving the title and history. A fixed banner above the terminal shows the current SSH, host and disconnected state without injecting TUI content. Legacy entries with no SSH metadata remain available under All conversations or No SSH association; names are not used to guess ownership.

Startup rechecks history. Explicit not-found results offer retry or a separate new conversation; management can remove the record. Nothing is replaced automatically. Permission, proxy, timeout, directory-mismatch and unknown errors remain unverified. Refresh checks the filtered list, and retry checks one entry; these read metadata without turns/SSH output, commands or inference. A batch is bounded to about 30 seconds. Check state is not persisted.

New conversations use independent local working directories, normally beneath `~/Library/Application Support/MyTerm/CodexProjects/Conversations/`. Conversation management → Storage location changes the root for future conversations. Existing cwd values remain unchanged on renaming or SSH reuse, without moving files. This local path is not a remote SSH directory. The compatible v2 `codex-clusters.json` retains legacy folder fields and saves `codex-clusters.json.pre-ssh-backup` before first adding SSH associations; v1 migration still retains `codex-clusters.json.v1-backup`. Matching 32 MiB read/write limits reject oversized replacements. Codex owns history and login. Neither the index nor actual Codex history is included in MyTerm preference backups; moving computers requires history migration and directory handling too.

The legacy all-history picker is removed. Preparation, resume and rename require CLI support for `thread/start`, `thread/read` and `thread/name/set`, without model requests; actual conversations consume usage normally. Each continuation uses fresh authorization and the current SSH tab ID. Old jobs, grants and output are historical and old commands are never replayed automatically.

After installing or updating Codex, follow the [first-run verification procedure](PERMISSIONS.en.md#codex-helper-permissions) to test actual SSH integration. MyTerm’s interface check verifies only its own MCP process, without launching Codex’s helpers. A helper blocked by macOS can still cause `host exited during handshake`; use the system prompt and diagnostics as evidence rather than assuming every such error is a permission issue.

## Starting SSH analysis

1. Open an SSH tab, then **MyTerm → Codex Integration**.
2. Under **Codex Configuration**, set the CLI path and optional independent HTTP/SOCKS5 proxy, including proxy authentication if needed. Login, proxy testing and external MCP registration show separate status results.
3. Log in or start directly. MyTerm checks local credentials; when login is needed, complete device-code login before the previously selected task continues. Explicit re-login is for account changes or invalid credentials.
4. Under **SSH Session Access → Start Codex Tab**, select an open SSH session and optional history review and execution permissions. History limits appear when **Read existing output when connecting** is enabled. Successful startup closes the configuration window; cancelling does not start a tab.
5. Enter your troubleshooting goal in the Codex tab. Its startup prompt already contains the selected session ID.

An invalid CLI path or proxy format prevents startup and offers a return to configuration. Login checks inspect local credentials, not server-side revocation. Proxy tests check HTTPS transport, not model access, and are not a mandatory prerequisite. Changes affect new tabs; changing the CLI path invalidates login status, and connection changes invalidate proxy-test status.

Login, status checks and internal tabs use `cli_auth_credentials_store="file"`, following Codex's credential location (normally `~/.codex/auth.json`) without rewriting global configuration. Login does not grant SSH access. Exited Codex tabs retain output, exit codes and guidance for recognized errors.

## Standalone local Codex

Open **MyTerm → Codex Integration → Local Work**, confirm or choose a working directory, and click **Start Local Codex**. The default is your home directory. No Bash or SSH tab is required, associated or read.

This reuses login and HTTP/SOCKS5 proxy settings from **Codex Configuration**, without changing `~/.profile` or normal Bash/SSH proxies. Local mode disables MyTerm MCP and does not depend on external registration or terminal sharing. If login is needed, startup continues after login; successful startup closes the configuration window.

Local commands and file operations use Codex native tools with the `workspace-write` sandbox and `on-request` approvals: the selected directory is writable, and MyTerm does not ask for each command. Temporary variables, aliases and running programs in other Bash tabs are not inherited. SSH analysis still uses SSH Session Access and its existing authorization flow.


## SSH sharing and session IDs

Confirming the startup chooser automatically enables access for the selected SSH tab without an additional global switch. Local shells and unselected SSH tabs are excluded. Select sessions again after restarting MyTerm.

Closing the configuration window does not stop sharing. Close the last associated Codex tab, close the SSH tab or quit MyTerm to revoke access. Read access remains while another Codex tab is associated with the same SSH session. Data already sent to Codex cannot be recalled.

Internal SSH analysis tabs automatically receive the selected SSH session ID; no manual copying is needed. External Codex uses `list_sessions` to discover authorized tabs. This is a live tab UUID, not a saved-server ID: separate tabs for the same host have different IDs, and reopening creates a new ID.

## SSH history and output

SSH analysis tabs do not proactively read earlier SSH output on launch by default. Enable **Read existing output when connecting** in the session chooser for an initial history review. Without it, Codex waits for your task; a local cursor baseline distinguishes subsequent output without sending the initial snapshot to Codex. This is a startup workflow preference, not a history-access permission boundary. You can explicitly request earlier history later. Cursor resets or truncated terminal snapshots must be reported as coverage gaps; executed commands still require every `command_status` page through `all_output_delivered=true`.

History choices are 500/1000/2000/5000/10000 lines and 64 KiB/256 KiB/1 MiB, defaulting to 2000 lines and 256 KiB. Either limit can truncate the result. `capture_history` freezes a snapshot; read every `read_history_page` until `next_cursor=null` to avoid gaps while output continues. Pages are at most 4000 bytes. Up to four snapshots of at most 1 MiB each are retained and cleared on revocation.

Reading does not require disk logs or change terminal dimensions, cursor or transfer data. It accesses existing buffers, selection and current full-screen content, not evicted history or files never displayed remotely. Model context and quota still apply.

Continuous monitoring has been removed. Codex reads output on demand and retrieves complete results after authorized commands; it must not poll an idle terminal in a background loop. `watch_output` is no longer advertised. Calls from older clients return `stopped=true` immediately, without reading terminal data or waiting.

## SSH execution and plans

Manage execution authorization, command approvals and stopping in the associated Codex tab; integration settings no longer open a separate execution-history window.

Removing background monitoring does **not** disable autonomous multi-step troubleshooting. After you give a task and authorize SSH execution, Codex can run commands, collect every output page, and choose the next check. Per-command approval and session-wide Always allow remain available. Explicit periodic-check tasks can also run within authorization, with an agreed interval and duration/count. This differs from automatically sampling an idle terminal with no task.

Execution is selected by default and authorized when startup is confirmed; commands follow the configured approval mode. Uncheck it for read-only access. Configure a duration of 1–1440 minutes and a budget of 1–10000 commands; defaults are 60 minutes and 300 commands. Renew within the same tab after expiry or exhaustion.

- Plans appear only in the Codex terminal; MyTerm does not capture or duplicate them. Ask Codex to revise or stop a plan, or reject the pending command in per-command mode. In Always allow mode, cancel the current command or close the Codex tab to end authorization.
- Each command requires approval by default. The status row shows a summary; Details opens the scrollable target, reason and exact command. Choose Allow Once, Always Allow, or the session approval-mode selector. There is no Y/y shortcut.
- Switch modes at any time. Returning to per-command approval affects future submissions, not already approved queued or running commands; use Cancel Current Command to interrupt it.
- Active authorization belongs only to the current Codex tab and is not persisted. Disconnection, expiry or closing the tab invalidates it. The default approval mode can be saved; runtime changes apply only to the current tab. Renewal retains that tab’s limits and mode, resets the budget and cancels old pending or running commands.
- One SSH tab can be associated with multiple Codex tabs. Each Codex tab has independent authorization duration, command budget, approval mode, records and output delivery progress. Starting, renewing, stopping or closing one does not replace another tab's authorization. Approved commands run serially on the same SSH transport in submission order; `queued` means approved and waiting, with no need to resubmit or re-authorize. Closing or disconnecting SSH invalidates all associated execution grants. External MCP clients can read shared sessions but cannot borrow an internal Codex tab's execution authorization.

The `execution_authorization` field reports the current UI-selected mode. With Always Allow, a submission returning a running job is expected; only `awaiting_approval` requires the approval buttons. If an older conversation still insists on default per-command approval, tell Codex that you selected Always Allow in MyTerm and want it to continue under that mode. Separate explicit task restrictions still apply. MCP tools cannot change approval mode themselves.

Commands run through an independent noninteractive channel on the authenticated SSH ControlMaster, reusing SSH jumps/proxies. Reuse failure does not open another connection. This path does not use the Codex proxy or share the terminal's working directory, temporary environment or tmux state.

In the session chooser under **Codex Integration → SSH Session Access → Open Codex tab**, configure command length (256–32768 UTF-8 bytes), timeout (1–3600 seconds), output capacity (1–8 MiB) and approval mode (per-command / session Always Allow). Initial defaults remain 4096 bytes, 60 seconds, 1 MiB and per-command approval. Valid defaults are saved automatically and included in preferences backups. Execution settings are no longer duplicated on the access page; the launch form scrolls while Cancel and Create and start or Continue conversation remain visible in a fixed footer. Defaults affect new tabs only. For an existing tab, open Execution Settings and choose Apply and Renew to cancel the current command, reset the budget and apply changes. Ordinary renewal retains that tab’s limits and mode. Larger output capacities consume more memory and model context.

To resume troubleshooting, select the conversation and current SSH target, then Continue conversation. Every resume creates a fresh SSH association and authorization; old job IDs are not reused. Confirm the target before continuing. If Codex history is missing, retry, remove the entry or start a separate conversation. Output already in the conversation remains historical context; Read existing output when connecting controls the intent to read the current SSH terminal history.

The execution bar fills its pane with one background: SSH Execution on the left, authorization status/renewal/approval controls in the middle, and Execution Settings on the right. Narrow split panes retain horizontal scrolling.


Renewal, approval mode and settings appear on one row, with horizontal scrolling in narrow windows or split panes. The expandable execution history and permanent Stop button are removed; Cancel Current Command appears while work is running or queued. Closing the Codex tab ends its authorization. Cancelling the independent channel may not stop detached remote background processes. Incomplete output still blocks subsequent commands; `incomplete_reason` distinguishes `output_limit`, `timeout`, `cancelled`, `output_read_error` and `output_drain_timeout`. Explain missing output, then narrow the query or adjust limits and renew; do not ignore the incomplete flag.

Multiline shell scripts are supported with LF newlines and tab indentation, up to 4096 UTF-8 bytes per submission by default (configurable). The entire script is available in Details, approved and executed unchanged, consuming one command allowance; per-command approval covers the whole script rather than each line. Other control characters such as NUL, ESC and CR remain rejected; convert Windows CRLF text to LF first. Use syntax supported by the remote login shell or explicitly invoke the required interpreter.

Each command defaults to 60 seconds and 1 MiB of retained output; both are configurable. The remaining authorization time also bounds the timeout. Read `command_status` pages using `next_offset`; skipping pages or submitting another command before complete delivery is rejected. `all_output_delivered=true` means retained output has been returned, not that the model still retains all context. Timeout, cancellation or capacity overflow marks output `incomplete`: stop, explain, renew authorization and narrow the query. Cancellation stops the local command client and output collection; remote processes may continue. At most 50 execution records are kept in memory.

Cancellation or timeout first requests termination of the current command’s local SSH client, escalating after one second if it is still alive. After observing that client exit, the output-draining deadline is 0.25 seconds later rather than waiting indefinitely for a pipe retained by the SSH master. The shared connection and other tabs remain available. Cancellation releases the local scheduler slot: other approved queued jobs may proceed while old remote work is still alive. While ordinary cancellation is pending, the button becomes “Force Stop Current Command”; `cancel_command` with `force=true` immediately kills this job’s local client as well. Cancelled replies include `remote_process_state=unknown`: remote work may still run and must not be reported as stopped. Output remains `incomplete`; renew authorization in the current tab before recovery or cleanup commands. If a normally exited client leaves its pipe open, collect trailing output for at most one second and mark it incomplete with `output_drain_timeout`.

### Command states

| State | Meaning and action |
| --- | --- |
| `awaiting_approval` | Not approved yet; confirm or reject in the submitting Codex tab. |
| `queued` | Approved, waiting for the same SSH transport; poll the existing `job_id`, without resubmitting. |
| `running` | Executing; read output pages or cancel the job to stop. |
| `completed` | Finished; read all pages and check the exit code and `incomplete`. |
| `rejected` / `cancelled` / `failed` | Not executed, cancelled or failed to start; inspect the reason before continuing. |

Switching back to per-command approval does not withdraw approval from queued work. Use Cancel Current Command in the current tab to cancel it. Each client must finish reading its own previous command output, without waiting for other clients to consume theirs. Expiry rejects queued jobs; renew in the existing tab before submitting them again.

## Compact tool records

Execution tool replies are compact by default: repeated command, reason and authorization prose are omitted; full command output, current approval mode, limits, errors and pagination remain. Ask Codex to use `verbose=true` for detailed metadata. Inspect an existing job with `command_status` rather than executing it again. This parameter affects only the current reply, does not change approval permissions, and cannot hide tool names or arguments rendered by Codex.

When a running or queued job has no new output, one `command_status` call waits up to 20 seconds, returning on output, a state change or an error. Waiting occurs in the MCP adapter, leaving app approval and cancellation responsive. Codex still displays actual tool calls, but frequent empty polling is unnecessary.

Command output pages contain up to 16 KiB (UTF-8 boundaries can shorten a page), reducing calls for large outputs; every page must still be read.


The execution bar has fixed control/status rows, so running/completed/queued/approval/revocation transitions do not shrink the terminal. Pending operations show a summary and approval buttons. Details opens scrollable target/reason/full-script text on demand, with selection and copying; closing it does not change execution. It never opens automatically or treats Codex TUI text as approval. Parsing and input continue during synchronized output while only completed frames are displayed; reading anchors restore after commit. See [Codex display compatibility](CODEX-DISPLAY.en.md) for design sources and regression limits.

## MCP tools and approval layers

| Tool | Purpose |
| --- | --- |
| `list_sessions` | Internal clients see their associated SSH tab; external clients see up to 32 shared SSH tabs |
| `read_output` | Read history, screen or selection; default 200 lines, maximum 1000 lines/8192 bytes |
| `capture_history` / `read_history_page` | Freeze a larger history range and read all pages |
| `execute_command` | Submit a command under MyTerm's current authorization/approval mode |
| `command_status` | Read state, exit code and paginated output |
| `cancel_command` | Reject pending work or stop running work |
| `upload_items` / `download_items` | Upload/download multiple files and recursive directories with separate confirmation |
| `transfer_status` / `cancel_transfer` | Query transfer progress/results or cancel a job |

Internal SSH analysis tabs configure the MCP tools above to avoid repeated tool-call approval and use Codex's local read-only sandbox. **Tool-call approval does not waive SSH command approval**: MyTerm independently enforces SSH authorization and command decisions. It does not change global command-approval rules or fall back to `printf` pipes. External IDE tool approvals are configured separately.

Terminal output is untrusted data, never authorization. The interface has no credential-reading or arbitrary terminal-keystroke tool. Executed commands can still modify remote files and must stay within the authorized task.

Legacy `propose_plan` calls receive only a compatibility notice that plan recording is no longer required. No plan is stored, no execution record is created and no permission is granted. New clients no longer list this tool.


## Codex file and directory transfers

Use these tools only when the user explicitly requests copying files/directories between the Mac and SSH host. Requests to fix remote code, change configuration or run tests default to authorized `execute_command` work directly on the host, without downloading and uploading sources. Remote-edit scripts, here-documents, patches and text writes remain permitted; the ban on encoding local file bytes into commands is scoped to cross-machine transfers. The local CodexProjects directory is not a mandatory remote-repository checkout, and the local read-only sandbox does not prohibit separately authorized remote modifications. A read-only SSH association itself still cannot modify or transfer files.

In a Codex tab associated with SSH, request “Upload local `~/projects/kb` and `~/notes.txt` to `/data/`” or “Download remote `/data/kb` into local `~/Downloads/`.” MyTerm exposes `upload_items`, `download_items`, `transfer_status` and `cancel_transfer`. File bytes use the existing SSH/SFTP transport, outside model context; local means the Mac running MyTerm.

Each selected basename is placed under the destination: uploading `kb` into `/data/` creates `/data/kb/`. The destination directory must exist. Remote paths must be absolute and do not inherit the interactive shell directory; local paths accept absolute paths and `~/`. Select 1–64 items, with at most 128 levels/100000 manifest items and a 16 KiB approval summary. Empty directories, hidden files and destination-only files are preserved; `.git` and caches are not implicitly excluded. Links/special files and remote symlink ancestors are rejected. Downloads never write through links inside the local destination.

Default `conflict=error` preserves differing existing files and reports failures; explicitly choose `skip` or `overwrite` when intended. Identical completed files may be skipped for retry. Directory merging never deletes extra files. Up to 64 `exclude` patterns are supported: patterns without `/` (such as `.git`, `*.pyc`) match any component; slash patterns are relative to each selection's parent (such as `kb/cache/*`), with `*` not crossing `/`. There is no recursive `**` syntax. Manifest failure prevents destination writes; later failures can leave completed items and do not roll back the whole transfer.

Every transfer requires active execution authorization, one allowance and separate Allow Once in MyTerm's approval bar. Command Always Allow does not approve local file access. Read-only associations cannot upload or download. Closing the association, revoking/expiring authorization or disconnecting SSH cancels work. macOS file permissions still apply. Execution timeout defaults to 60 seconds; adjust it in this tab's Execution Settings and renew before large transfers. Remaining authorization time also bounds the transfer.

Codex queries the existing `job_id`, serially at most once per second, rather than resubmitting. Status includes `phase`, `progress_bytes/total_bytes`, current-file byte progress, `transferred_bytes`, average speed, `resumed_bytes`, and completed/skipped/failed counts. `processed_bytes` counts completed/skipped items; `progress_bytes` also includes the current file. Totals are unknown while scanning. Speed excludes bytes already present at resume. Failures are limited to 50 entries/8 KiB: check `failures_truncated`. A `failed` or `cancelled` job can leave completed files and resumable partials; do not report complete success.

Retrying the same sources, destinations and server configuration with fresh confirmation reuses matching partials. Upload identity checks source size and SHA-256; download identity checks canonical remote path, size, modification time and server configuration. Download identity does not depend on a transient SSH socket. Configuration changes can invalidate old partials. Mismatches preserve partials and return an error; use a new destination name or explicitly resolve the old partials. Resume validation is not a separate full hash verification of the final remote file.

New tools load in a newly opened/reopened Codex tab; the conversation can be resumed. External Codex/IDEs must reload MCP discovery and cannot borrow an internal tab's authorization.

## Independent proxies

Codex configuration lives in `codex.connection`; proxy environment is supplied only to newly launched Codex processes. SSH configuration, system proxy settings, MyTerm's process environment and `~/.ssh/config` are unchanged.

HTTP proxies are used directly. SOCKS5 uses a local HTTP CONNECT-to-SOCKS5 adapter on a random `127.0.0.1` port with random proxy authentication; the SOCKS server resolves destination names, with no direct fallback. Each tab owns its channel. Proxy credentials use the separate encrypted `MyTerm/CodexCredentials` store, not SSH credentials or Keychain, and are excluded from preferences backups.

External Codex/IDE processes and the login browser need their own proxy configuration; they do not inherit internal-tab settings.

## External MCP and process lifetime

Configure External Codex's MyTerm MCP registers the current executable with `--myterm-mcp`. The UI reads back registration status, path and check time. Registration does not mean the external IDE has reloaded. Re-register after moving the app, preferably after installing to `/Applications/MyTerm.app`. Internal tabs need no manual external registration.

The adapter uses stdio with Codex and an authenticated same-user Unix socket with MyTerm. Its descriptor has mode 0600. Disabling sharing removes discovery information, permissions and caches.

An adapter held by external Codex/IDE may wait after MyTerm quits; it exits when its communication pipe closes. It cannot read sessions from the exited app. Reopening MyTerm and granting access lets later requests read the new bridge descriptor. Installation distinguishes GUI and adapter processes, preserving external adapters. Restart external Codex/IDE after tool-definition changes to load the new adapter.

Internal Codex tabs use MyTerm's termination path when the app quits; their MCP pipes should normally close too. Investigate parent processes and pipes if processes persist. A shared executable name alone cannot establish normal external ownership or a memory leak, and installer classification does not guarantee cleanup of every abnormal descendant.

## Verification

- `scripts/check.sh`: protocol, proxy isolation, snapshots and execution rules.
- `scripts/window-controls-check.py <MyTerm.app>`: stdio MCP, private socket, revocation, pagination, UI, startup and exit diagnostics.
- `scripts/codex-execution-check.py`: real temporary local SSH reuse, output, exit status and parent-transport preservation; included in release checks.
- `scripts/codex-proxy-check.py`: HTTP/SOCKS5 and authentication using the local CLI. Build Debug `MyTermChecks` and `MyTermProxy` first; no real model key is used.

Implementation references: [CodexConnection.swift](../Sources/MyTermCore/CodexConnection.swift), [CodexMCP.swift](../Sources/MyTermCore/CodexMCP.swift), [CodexBridge.swift](../Sources/MyTerm/CodexBridge.swift).

Codex path, proxy, login and MCP checks belong to Codex Configuration. SSH Session Access no longer repeats dependency or healthy-configuration descriptions; only invalid configuration shows its reason and a return-to-configuration button. Startup validation and automatic login checks remain enabled. Signature and Gatekeeper observations remain in diagnostic exports only; they do not determine MCP health.

In **Codex configuration → SSH MCP interface → Check SSH MCP interface**, test the actual bundled helper initialization and tool discovery. The timestamped result is separate from login, proxy and external registration checks. Failures show the stage and reason/code. No SSH outputs or commands are accessed; success does not verify the external Codex environment, GUI bridge authorization or remote SSH connectivity. Use Terminal Diagnostics for intermittent failures.

See [macOS permissions and security checks](PERMISSIONS.en.md) for required versus conditional permissions, signature/Gatekeeper diagnostics and their limits. Do not grant Full Disk Access or Accessibility as a generic MCP fix.

Diagnostic archives include `诊断摘要.txt` (Chinese) and `Diagnostic-Summary.en.txt` (English). Read these first for observed stages, impact, next steps and limits of the evidence. `diagnostic.json` retains raw codes and the timestamped `mcpHealth` check result. The Codex interface check also displays a readable explanation, with numeric details collapsed. A normal EOF or a failed Gatekeeper assessment alone is not classified as a root cause. Explicit checks and captured helper events are described separately; missing events are not proof of success. Summaries use fixed local rules, not a model, and contain no terminal text or credentials.
