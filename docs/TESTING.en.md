# Testing and maintenance

[简体中文](TESTING.md) · English · [README](../README.en.md)

Codex execution configuration regression checks cover command byte bounds, settings serialization and backup validation, nested JSON transport for larger requests, output paging beyond 1 MiB, incomplete reasons, approval modes and renewal isolation, plus bilingual control rows and scrolling configuration forms.

## 4.0.1 background SSH authorization

Run the shared window suite on each bundle. The background fixture starts the installed Codex CLI against an isolated provider and a loopback SSH master. It uses `mcpServer/tool/call` on the production App Server connection. Only the fixture descriptor is supplied by the test. Never supply the association to that adapter in the test.

Check the current binding and grant, denial after revocation, a mouse click on Renew, and execution through the adapter. Close the tab, reopen the same thread, expire the new grant, repeat the click, require per-command approval and compare the exact output, exit status and sibling quota. The provider is synthetic. Live models and remote clusters require separate verification.

## 4.0 Codex regression coverage

- The shared background test uses the stdio MCP adapter and authenticated loopback SFTP. Fill the 50-record history, submit downloads and uploads, verify pending approval and no early writes, recover the ID, repeat without spending quota, check cross-tab isolation, approve via the bridge and compare bytes. Check automatic completion and failure delivery, retained error details and unknown IDs. The approval action is simulated.
- Shared window checks verify the default operations profile, server read-only binding, one-time development override, timeout guidance, Codable round-trip, bilingual approvals and scrollback followed by Chinese input. Verify on-device that saving survives restart, Cancel discards changes, Markdown import/export preserves text, read-only hides execution, and all reporting and failure preferences affect new conversations.
- Background delivery and question badges default on. Notifications and sound default off. With the real CLI, a synthetic provider and loopback SSH, check two independent jobs, new input before completion, automatic continuation, structured answers, revocation and renewal. Manually compare background off and unsupported CLI fallback. Toggle badges, notification permission and sound independently. Click a notification and verify tab selection.
- Verify long output with remote files and counts, explicit page dismissal and retained cursor. Physical trackpad scrolling, marked text, production clusters, model choices, installed-app settings and system notifications require separate acceptance.

## Full regression entry point

Run from the repository root. Requires a macOS GUI session, Swift, system OpenSSH/SFTP, Codex CLI, tmux, lrzsz, and a separate Python environment with `scripts/requirements-password-test.txt` installed. Missing dependencies fail rather than silently skipping suites. Rebuild `MyTermChecks` for the selected configuration after core, vendor or test source changes; the runner rejects a core binary older than those Swift sources and an app older than its Swift sources. This timestamp guard prevents a common stale-binary mistake, but does not prove source identity when timestamps have been preserved or altered.

```bash
bash scripts/check.sh
bash scripts/build-app.sh debug /tmp/myterm-check/Debug/MyTerm.app
python3 scripts/check-all.py /tmp/myterm-check/Debug/MyTerm.app --configuration debug
```

`--password-python` selects the password-test virtual environment, defaulting to `.test-venv/bin/python`. `--logs` selects a log directory; otherwise a temporary directory is created. Individual logs and `summary.json` retain exit codes and timings. The default stops at the first failure. For an audit use `--keep-going`: independent suites continue, while later GUI suites are marked blocked after a GUI failure because fixtures may remain active. Any failure still produces a nonzero exit. The summary records passed/failed/blocked suites and pending suites, so unexecuted work cannot look like a pass. Fix failures and rerun affected checks. GUI suites run serially to avoid competing for focus; avoid interacting with test windows.

Release checks require matching core binaries and the intended app:

```bash
swift build --build-system native -c release --product MyTermChecks
bash scripts/build-app.sh release /tmp/myterm-check/Release/MyTerm.app
python3 scripts/check-all.py /tmp/myterm-check/Release/MyTerm.app --configuration release
```

After installing and starting XQuartz, add `--x11` to test real windows with forwarding disabled, untrusted and trusted, plus channel-exit cleanup. `summary.json` records whether it was requested. Alternatively run `python3 scripts/x11-check.py`, selecting the build with `MYTERM_TEST_CONFIGURATION`.

The app argument can also be `/Applications/MyTerm.app` or a copy from the DMG. This entry point does not build, install, publish or modify releases. `swift test` is not a substitute: core regressions use the `MyTermChecks` executable target.

Split regression covers nested top/bottom and left/right layouts, real terminal mouse focus, move/detach, closing and collapse, saved-layout restoration and shortcut persistence. Core checks cover layout collapse, invalid references and shortcut conflicts. Divider proportions are not persisted. Regression checks also verify initial equal halves, stable sibling bounds when nesting, and retained parent proportions after manual resizing, further splitting and child closure.

Broadcast regression uses isolated Bash PTYs and file results to verify execution in two targets, unselected isolation, readiness confirmation, input bounds, Codex/disconnected/stale-connection rejection and cleanup on tab/layout changes. Submitting terminal input is not treated as proof of remote success.

Update regression covers version comparison, architecture selection, download URL restrictions, SHA-256 and size checks, and fixture GitHub HTTP success, rate limits and errors. `scripts/update-installer-check.py` uses temporary signed apps to verify replacement, preservation on version/signature failures and rollback on launch failure; it does not modify the installed user app.

## Feature coverage map

| Feature | Checks and scope |
| --- | --- |
| Local shell, PTY, exit, sizing, Unicode | `MyTermChecks`, Debug smoke, window checks |
| SSH authentication, aliases, compression, jumps, HTTP/SOCKS5, L/R/D forwarding | `integration-check.py`: temporary loopback sshd, proxies, echo services and multi-hop combinations |
| Password save, reuse, rejection and rotation | `password-check.py`: real OpenSSH askpass and temporary encrypted database |
| Group tree, drag, session restore/import/export | Core archive/group checks and window group/tab-drag checks |
| SFTP files/directories, hidden/empty folders, resume, conflicts, links | Core real-SFTP checks including atomic/portable replacement; overwrite/skip/batch choices and connection preservation after conflict cancellation; UI selection, batches, file promises, detached window, disconnect/cancel |
| ZMODEM and trzsz | Real helpers and PTY upload/download, byte comparisons, rates, tmux and drag paths |
| tmux, copying, IME, font zoom, reconnect | Window checks and real SSH/tmux, including less replay, streaming selection and R/r |
| Themes, colors, opacity, fonts, seven vertical settings categories, the three-section Codex sidebar, Chinese/English | Complete window checks, repeated language changes, small windows and scrolling |
| Password/key management, references, deletion approval, backup | Core encryption/tampering/format tests and bilingual credential UI checks |
| History opt-in, limits, compression, cleanup, export, memory budget and metadata release | Core/history window checks; 200 metadata cleanup cycles, shared budgets, width changes and opt-out |
| PTY lifecycle | 100 retained exited objects, 2 MiB final output, EOF before exit, restart and HUP/TERM-ignoring child cleanup |
| Codex reads, pagination, retired monitor/plan compatibility, failed-start rollback, last-owner tab revocation, execution approval/renewal/revocation | Core protocol and window MCP/private socket checks; real SSH independent execution channel |
| Codex login continuation, MCP paths, proxy isolation | Simulated PTY login, real CLI argument parsing, HTTP/SOCKS5 synthetic HTTPS targets |
| X11 forwarding | `x11-check.py`: production SSH arguments, temporary sshd, real XQuartz windows and exit cleanup |
| Release/install consistency | `package-release.sh`, `create-dmg.sh`, `install-release.sh`: multiple app forms, window checks, signatures and complete bundle comparison |

See the [terminal interaction regression matrix](SELECTION-REGRESSION.en.md) for exact scenarios and remaining combinations. Mouse options, font/history persistence and group dialog/drop checks run in the shared Debug/Release/DMG window suite, rather than only Debug smoke. The welcome-page/About/PTY app-smoke entry also runs in Release and actual-DMG packaging checks; both full configurations use the same suite set.

## Focused regressions

Paste regression checks the first-click acceptance policy with an inactive terminal window, then sends a single right-button press/release through NSWindow and checks the exact UTF-8 bytes, multiline text, bracketed-paste boundaries, normal/alternate screens and remote mouse modes. It also checks restored focus and native activation for left-click, Shift+right-click and disabled paste. Physical switching from VS Code and user tmux configurations still require manual confirmation.

Jump-credential regression checks cover saving from the editor, blank retention, shared-route reuse, rejection and replacement, legacy record/name migration, ambiguous-prompt isolation, copied multi-hop routes and password references.

Trackpad regression checks cover page-key encoding from actual scroll events, fast mode, accumulated gestures, throttling, reversal, ignored momentum, and normal-shell/mouse-wheel isolation.

Keyboard-repeat regression checks cover the app-scoped accent-menu policy, repeated h/j/k/l/a events with an ASCII input source in normal/alternate screens, and Chinese preedit/commit. The original input source is restored. Synthetic repeats do not replace a physical long-press test; OS long-press thresholds and repeat rates still require manual verification.

Tab-menu regression sends full press/release gestures through NSWindow: single selection followed by right-click or Control-click, padding/edge hit areas, persistence after release, close buttons and action targets. Native drag payload checks cover reordering and invalid payloads. Additional cases cover primary-typed events with secondary button numbers, duplicate suppression for one press, and keyboard focus after switching. Rename checks use the real menu and dialog to verify immediate title/width updates, repeated edits, cancellation, and names after switching/reordering. Context-click checks also cover automatic selection of inactive tabs. Resolve live views and visible hit points after a tab switch; track the tested menu’s begin/end notifications, including an actual closing event, rather than another menu’s lifecycle. Physical trackpad input still needs manual confirmation.

Forwarding-editor checks cover removing a middle rule, preserving other rules, stale IDs, saving/reloading an empty list and adding a rule again.

Codex inline approval checks switch languages repeatedly in the same window and recognize English labels in rendered button snapshots. Core checks cover the default executable and custom-path serialization.

Codex regressions also cover two clients on one SSH transport: independent grants, quotas, approval and output pages, serialized execution, independent expiry, renewal and close cleanup. A real stdio adapter verifies that tool arguments cannot override its environment-provided association.

## Limits of coverage

These are feature regressions, not 100% line/branch coverage or exhaustive combinations. Passing tests does not establish that no defects remain.

- X11 window checks require XQuartz and use loopback SSH with xmessage; they do not validate all remote graphical applications or GPU acceleration.
- Codex proxy checks make no real model requests and do not validate paid accounts, quota or model diagnosis quality. Simulated login continuation does not replace a real account login.
- File promises and panel gestures have programmatic checks; actual Finder drag-and-drop, device IMEs, screen sharing and long-running usage still need manual acceptance.
- Loopback networking does not validate public-network latency/loss, every remote SSH/SFTP implementation or hardware key.
- Apple Silicon results do not validate Intel or the minimum supported macOS on real hardware. Short process-cleanup checks cannot prove the absence of long-term memory leaks.

## Maintainability rules

Keep protocol/persistence in `MyTermCore`, windows/interactions in `MyTerm`, and gestures separate from session/group mutations. Extract focused responsibilities, not arbitrary file fragments. Timers and child processes need shutdown paths; asynchronous results must check connection identity; pagination and recursion need bounds. Reproduce defects before checking fixes.

`MyTermApp` and `CodexBridge` still carry substantial UI orchestration. Prefer focused modules for new behavior and retain regression entry points during extraction. Record third-party SwiftTerm changes in `vendor/SwiftTerm/MYTERM-PATCH.md`; preserve upstream licenses.

Terminal diagnostics checks cover opt-in recording, 15-minute expiry, ring capacity, concurrent writes, clearing, and exported ZIP round trips. Terminal input checks cover output following after selection and resumed input, keyboard-protocol changes after composition ends, and the first ASCII Return press in normal/alternate buffers with multiple keyboard modes. Synthetic events do not replace physical-device or long-running real Codex interaction checks.

Codex launch-form checks expand all settings in Chinese and English at 640×480 and 800×700, verifying that Cancel and launch buttons remain fully visible outside the scroll view.

Resume regressions cover native history-picker arguments, binding a new SSH UUID, rejecting old UUIDs, and authorization/association cleanup. Control-bar checks cover full-width layout and scrolling in narrow windows. `scripts/codex-resume-check.py /path/to/MyTerm.app` uses the real Codex CLI with isolated configuration and a synthetic conversation to verify restored text and fresh MCP initialization, without reading private conversations or calling a model. Release packaging runs this check; it does not replace real-account or model-behavior testing.

Disconnected SSH status-bar checks resize through wide and narrow pane widths in both languages, verifying full-width content or horizontal scrolling.

OpenSSH export checks use system `ssh -G` to verify independent users/ports for sessions sharing a host, stable aliases, existing-host collisions and repeated inputs.

Shared-jump regressions cover exact legacy backups, definition deduplication, route/authentication isolation, propagated updates, independent copies, dangling references, conflict rejection, archives/reloads, and unchanged credential indexes. Editor checks verify password reveal/hide preserves draft text, starts masked, and never saves passwords in configuration JSON.

SSH inventory regressions cover deleted nodes still referenced as jumps, current/snapshot export scope, saved/missing/unknown credentials, explicit key-file availability, unreferenced passwords, asynchronous loading and bilingual small-window scrolling. Checks do not attempt real login or verify password correctness.

Jump-host regressions cover independent persistence, reference protection, propagated edits, deletion, bilingual minimum layout and archive compatibility. `scripts/jump-probe-check.py` uses temporary keys and isolated loopback sshd to verify direct/routed SSH, wrong keys and cancellation; it never connects to user servers.

`scripts/jump-password-probe-check.py` runs an isolated password-only SSH server that rejects all remote channels. It verifies saved-password reuse, wrong-password rejection, absence of shell/exec requests and connection cleanup. Release GUI checks run it using `.test-venv/bin/python` with `scripts/requirements-password-test.txt`; override with `MYTERM_PASSWORD_TEST_PYTHON`. This simulates restricted server capabilities, not validation on an actual Windows host.

- `scripts/codex-cluster-check.py .build/release/MyTermChecks`: real Codex create/name/rename/persistence, directory isolation and native UUID resume with isolated CODEX_HOME and a loopback mock provider; no model requests.

Conversation regressions retain legacy-index migration, original backups, Default migration, original cwd and open-thread removal protection. Folder controls are removed; legacy preservation remains covered in core checks. The shared Debug/Release/DMG window suite runs `CodexConversationChooserCheck` with real bilingual SSH choice, cross-target continuation, management navigation, create, rename, retry and removal confirmation, asserting native Codex names, persisted indexes, directories and files. It checks independent management browsing, cancelled mutations, busy/initial gating and disconnected-target disabling. `CodexDisplayCheck` verifies a fixed PTY size across target renaming, disconnect, closure and long labels. Prior SSH-metadata loss and the disconnected-button failure evidence are retained.

`CodexClusterRefreshCheck` retains initial/loading/cancelled state, missing versus unverified classification, original-UUID recovery, title refresh without last-opened changes and explicit separate creation retaining the original. Isolated protocol fixtures request no inference and do not establish acceptance across all CLI error formats, real histories, cross-computer migrations or physical input devices.

| Item | Default and persistence | Behavioral checks |
| --- | --- | --- |
| SSH and new/continue intent | No initial target/chat; default to this SSH’s chats; transient selection | SSH above conversations, actual selection, disconnect gating, explicit cross-target reuse |
| Suggested name | Selected SSH name, editable, numbered duplicates | Real creation field, validation, 100-character boundary, native Codex title synchronization |
| SSH usage | Saved-server ID persisted after successful launch; used targets retained; legacy entries unassociated | Reconnect with a new tab, sequential reuse, successful recording, stable backup and cwd |
| Management/filtering | All SSH by default; unassociated/search filters; independent browsing | Explicit use, create without launching, rename, cancel/confirm removal, open-thread protection |
| New-conversation storage root | CodexProjects default; custom value persisted | Custom creation/reset, existing paths/files and hidden legacy groups preserved |
| Check state | Not persisted; initially unchecked, disabled while loading | Explicit absence, ambiguous failure, original-UUID retry, separate creation retaining old records |


Management checks assert four aligned, non-overlapping columns at minimum size and SSH filtering against visible rows; hidden SwiftUI cache rows with empty visible bounds do not count as displayed results. The shared Debug/Release/DMG window suite runs `TerminalContainerFocusCheck`: the previous implementation reproducibly fails active-terminal detach/reattach; three remounts must restore focus while retaining existing editors and inactive-pane responders. `--tab-context-only --tab-context-stress` adds three drag/context-menu rounds with responder diagnostics on failure. The remount fix does not establish a fix for every prior early menu closure.

MCP diagnostic pipe regression: `python scripts/mcp-diagnostics-check.py /path/to/MyTerm.app` uses isolated temporary files to cover handshake, discovery, EOF, malformed input, size limits, closed output pipes and privacy boundaries without calling SSH tools. Packaging, DMG and installation checks all run it.

Diagnostic-summary regressions cover Chinese/English explanations, unchecked/no-event states, unknown reasons without raw-text echo, normal EOF, dropped events, failing helpers alongside a successful probe, and both readable files matching the original metadata in the actual ZIP.

SSH forwarding regression: `scripts/codex-execution-check.py` exercises production ControlMaster operations against an isolated local sshd and echo server: local/remote/SOCKS traffic, cancel/re-enable and occupied ports without ending SSH. `SSHForwardCheck` covers waiting, failures, retry, disable, stale replies and bilingual panel bounds. `FullscreenScrollCheck`/`TerminalScrollCheck` exercise Codex wheel isolation and fractional motion across buffer switches. Extended user Codex scrolling still requires field validation.

Codex transfer regressions in `scripts/codex-execution-check.py` use temporary loopback sshd/SFTP and the production worker to check multiple sources, recursive empty/hidden directories, Unicode/literal names, filters, conflicts, progress, upload/download interruption and nonzero resume offsets, link rejection, no fallback login and parent-SSH preservation. Approval checks cover command Always Allow independence, association isolation, read-only denial and revocation. Failure lists are bounded. These checks do not establish every remote server, real network disconnect or arbitrary filesystem race.

Paste checks also assert that the target becomes the keyboard window. Scroll diagnostics include actual gestures, before/after positions, history rows, trimming and clear counts. Passing append-output anchor checks does not establish a fix for real Codex jumps.

The Codex proxy fixture selects an explicit CLI with `--codex` (defaulting to the app’s CodexConnection executable), rather than a PATH wrapper that may overwrite proxy variables. `check-all.py --codex /path/to/codex` records its executable path/hash and passes it to the proxy check. It uses an isolated `CODEX_HOME`, retains synthetic CLI failure diagnostics and stops its own daemon before cleanup; it must neither reuse nor stop the user's daemon.

Codex transfer-scope checks exercise startup prompts, MCP initialization and tool discovery for explicit cross-machine copies and authorized remote-edit permission. They do not call a model or establish that a model can never misinterpret instructions. CSI 3J replay checks cover real buffer clearing, a temporary reading image, chunked/repeated replay, content anchors, queued wheel intent, bottom follow, bounded fallback, keyboard/buffer cleanup and ordinary-shell isolation. Two user metadata captures identified the clear mechanism; private contents/session details are not used as fixtures.

Focused replay check: run the isolated test app with `MyTerm --smoke-test --window-controls-check --codex-replay-only`. The same check runs in full window regressions, validating visible text pixels/alpha during replay and the real two-second AppKit common-mode timer. Cluster/resume fixtures stop their own daemon before deleting their isolated CODEX_HOME to avoid background plugin writes racing directory cleanup; user processes are not stopped.

GUI checks require a logged-in, unlocked macOS desktop. `window-controls-check.py` and `check-all.py` read console availability; locked/unavailable desktops are recorded as `blocked` with a nonzero exit, never as passing UI regression. Unlock and rerun affected suites while retaining prior logs; do not automate unlocking or weaken focus assertions to obtain a pass.

Codex cancellation regression: `scripts/codex-cancellation-check.py /path/to/MyTerm.app` is part of the shared window suite for Debug, Release, the actual DMG copy and the installed app. An isolated loopback SSH server, temporary keys and the real execution bridge cover long-command timeout, repeated cancellation, `force=true`, bounded completion, queued work in another association on the same SSH transport, output isolation, the incomplete-output barrier, renewal and recovery in the existing tab, and master survival/usability after late remote writes. Core checks also cover descendants holding output pipes, immediate forced termination after ignored SIGTERM, and output draining after normal exit. Compact and verbose MCP replies must preserve unknown remote state and forward force. The previous implementation was reproduced on this machine remaining running after timeout until the remote command ended. Real Windows SSH servers, kernel-blocked processes that do not promptly exit on SIGKILL, and physical mouse operation of the force button still require field validation. Local client exit does not prove remote process termination.

See [display compatibility and regression limits](CODEX-DISPLAY.en.md) for Codex display checks: real PTY grid stability across approval modes/locales/narrow-wide windows/lifecycle, actual Details-button long-script scrolling and clipboard contents, forced CoreGraphics pixel stability, alpha/input/coalescing/watchdog/resize, actual Metal presentation, and real CLI synthetic-history replay with exact RGBA comparisons and 160 unique markers. All run in the shared window script. Window/view point metadata must match live views, and older exports without these optional fields must decode.

PTY regression adds a controlled lost exit notification: cancel only the fixture process source, let the real child close its PTY before exiting, and require complete END output, exact exit status, exactly one callback and reaped PID/FD. The old implementation deterministically times out. Cancelling an old launch with a pending retry and immediately restarting must leave the new child untouched. Existing 100-cycle, 2 MiB tail-drain and uncooperative-child assertions remain. This runs in both Debug/Release core suites, while window and SSH integration continue checking production paths.

The EOF-before-exit cancel/restart fixture revokes only the forkpty terminal owned by that isolated child session and asserts the old PID is still alive before cancelling/restarting; user terminals are untouched.

Large-index regression: a v1 index below 8 MiB expands past the old read limit when cwd is preserved per conversation. The matching new 32 MiB read/write limit must accommodate that migration and reload. Writes beyond the new limit must fail before replacement/backup, preserving original and backup bytes; reducing entries permits a successful save/reload retry.

CLI fixtures share `MYTERM_TEST_CODEX`: the full runner supplies `--codex`, and package/window checks default to the app CLI path, avoiding PATH wrappers rewriting isolated test environments. `codex-fixture-cleanup-check.py` covers vanished/permission-racing groups, exit at the timeout boundary and truly stuck children. Actual wait/reap is required; live fixtures are never silently ignored.

X11 windows may disappear while xwininfo traverses the tree. `x11-window-tree-check.py` verifies that only recognized BadWindow/BadDrawable responses are retried as incomplete snapshots. Partial output cannot prove appearance, and a failed query cannot prove disappearance. The original 100-attempt bound and real appearance/disappearance assertions remain; unknown errors still fail immediately.

## 2026-12-20 SSH execution settings and recovery (3.5.7)

Core checks cover defaults, legacy 1/60/3600-second backups and invalid bounds. Shared window checks cover per-command caps, truncated pages, loopback SSH nonzero exit after a reminder, continued queries after hard timeout without renewal, tool cancellation and manual pause/resume. Manually edit disconnected defaults in both languages, restart to check persistence, restore defaults, toggle read-only and inheritance, and verify launch and renewal overrides leave defaults and local work unchanged. Vary transfer and command caps independently with slow transfers. Field checks require a nonresponsive BMC and actual model continuation.

Run `scripts/password-check.py` with the project test environment for real OpenSSH, a rejected test key, automatic and password-only login, rotation, prompt counts and one named SQLite entry. The shared window suite runs `scripts/ssh-fallback-check.py` with and without trzsz for a single password retry after the SSH key limit. Core tests cover cancellation, failure, no-save, equivalent prompts and user separation. Live corporate aliases, multi-factor policies and physical password dialog entry need field checks.

## Renewing a live SSH grant

Run the shared window suite on Debug, Release and the DMG copy. After a soft reminder, renew from 60 to 300 minutes, raise the hard cap, lower it again and read the remaining page past the original deadline. Verify process identity, explicit shorter timeouts, queue order, parallel completions, open questions, transfer approval, exact bytes and the first cancellation cause. Check factory values of 300 minutes, 1000 commands and 300/1800/600 seconds. Manually verify saved overrides after restart, reset, read-only mode and both languages. Loopback tests use a simulated model and do not exercise a live cluster.
