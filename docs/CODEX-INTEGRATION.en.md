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

### Organize Codex conversations by cluster

SSH connection setup provides a Default group (initially named `Default`, which can be renamed), so creating a cluster first is optional. Existing clusters remain selectable and saved SSH-to-cluster associations are retained. The default group can be managed and deleted like any cluster; using the default entry again recreates it as needed. Select an SSH connection and optionally choose or create a cluster such as GMI Dallas. SSH head nodes are connection entry points: a cluster may use different head nodes, and one SSH connection may serve different clusters. MyTerm remembers the last cluster selected for a saved SSH configuration; verify it before starting.

Opening the chooser with the default group starts a new conversation. When explicitly selecting a cluster or recalling a saved SSH association, its most recently opened conversation is selected for continuation if available. Turn off Continue an existing cluster conversation to create a new one. The default name is Daily operations; a conversation may cover multiple topics across days. Names omit dates unless duplicated, when `MM-dd HH:mm:ss` is appended; a same-second collision uses milliseconds, never `(1)` or `(2)`. MyTerm labels the tab `Codex · Cluster · Conversation`. Use `/rename` inside Codex to rename it; MyTerm reads the official title when refreshing conversations or on the next resume; the date is the last opening from MyTerm.

Names are persisted through official `thread/name/set`; resume uses the Codex thread UUID rather than a temporary SSH tab UUID. Every resume creates fresh SSH association and authorization; confirm the target before continuing an old task. MyTerm prevents opening one managed conversation in multiple tabs to avoid mixing SSH contexts; create separate conversations for parallel tasks.

MyTerm manages these groups separately from native Codex projects. Refresh conversations checks only metadata for existing entries in the selected group and updates names. It does not request conversation turns or SSH output, run SSH commands or start model analysis. Status distinguishes unchecked, available to resume, not found and unable to verify. Unknown errors, permission failures and timeouts are not deletion evidence. The batch is limited to about 30 seconds; an ambiguous failure stops further queries and preserves all entries for retry. Results describe this check only and reset when reopening the chooser; resuming still validates the directory again. Refresh does not change the last-opened date.

Rename group changes only the display name, preserving its ID, directory, conversation IDs and SSH associations. A renamed default group remains the default entry. Existing tab titles stay unchanged; newly opened tabs use the new name. Deleting the default group recreates it on the next opening.

Per-cluster directories default to `~/Library/Application Support/MyTerm/CodexProjects/`. On the launch page, use “Storage directory for new clusters → Choose directory…” to select a location or restore the default. Changes apply only to newly created clusters. Existing clusters retain their original paths, shown as the current cluster directory; files and Codex historical working directories are not migrated. Organizational metadata remains in `codex-clusters.json` under MyTerm’s application support directory. Codex still owns history and login; its database is not copied or edited. This directory is local project context, not a remote SSH directory, and does not expand local write permissions. This feature requires a CLI supporting `thread/start`, `thread/name/set` and `thread/read`. Preparation uses the independent Codex proxy without model requests; actual conversations still consume usage normally.

MyTerm maintains its cluster and conversation list independently, so deleting a conversation in Codex does not automatically remove its local entry. Select an entry and use “Remove conversation entry”, or use “Delete cluster” to remove the cluster, its local conversation entries and remembered SSH-to-cluster associations. Both require confirmation and remove only MyTerm metadata, preserving Codex history and all project files. Close open conversation tabs before removal. SSH configurations are preserved.

The cluster list contains conversations created through this entry point. Resume from all Codex history (legacy picker) remains available for old chats. They are not automatically renamed or migrated, and automatic desktop project-sidebar creation is not guaranteed. The cluster index and Codex history are not included in MyTerm preferences backups. Moving to another computer also requires transferring Codex history and handling directory changes; copying the index alone cannot restore chats.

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

In the session chooser under **Codex Integration → SSH Session Access → Open Codex tab**, configure command length (256–32768 UTF-8 bytes), timeout (1–3600 seconds), output capacity (1–8 MiB) and approval mode (per-command / session Always Allow). Initial defaults remain 4096 bytes, 60 seconds, 1 MiB and per-command approval. Valid defaults are saved automatically and included in preferences backups. Execution settings are no longer duplicated on the access page; the launch form scrolls while Cancel and Confirm and launch remain visible in a fixed footer. Defaults affect new tabs only. For an existing tab, open Execution Settings and choose Apply and Renew to cancel the current command, reset the budget and apply changes. Ordinary renewal retains that tab’s limits and mode. Larger output capacities consume more memory and model context.

To resume troubleshooting, reopen SSH, select the current SSH tab and cluster, then choose **Continue an existing cluster conversation**. For older chats outside the cluster index, enable **Resume from all Codex history (legacy picker)** and choose a conversation in Codex’s native picker. MyTerm reuses its configured proxy. This restores the Codex conversation, not the old SSH transport. A fresh association binds to the current SSH UUID, even after MyTerm restarts. `list_sessions` returns the current UUID, connection instructions and authorization status; requests using an old UUID are rejected with rediscovery guidance. Old authorizations, job IDs and unfinished commands are not reused as current jobs. Check the target before asking to continue. Output already in the conversation remains historical context; **Read existing output when connecting** only controls the intent to read the current SSH terminal’s history. Codex owns the conversation history; MyTerm maintains only a cluster index without copying conversation files. The legacy picker requires a CLI supporting `codex resume --all`. See the [official Codex resume reference](https://learn.chatgpt.com/docs/developer-commands?surface=cli#codex-resume).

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
