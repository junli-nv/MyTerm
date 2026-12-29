# MyTerm development context and handoff

[简体中文](DEVELOPMENT-CONTEXT.md) · English · [User guide](../README.en.md) · [Workflow](../AGENTS.md)

This document distills the long-running development conversation into repository-owned decisions. It is neither a transcript nor a complete manual. It includes only MyTerm context, excluding credentials, private machine details, real session IDs, terminal output and unrelated remote failures. Code, tests and user documentation define current behavior; [CHANGELOG](../CHANGELOG.en.md) records historical releases. New requirements may revise these decisions. Old conversations are not permanent authorization.

## Starting a new session

Give a new Codex session or contributor this prompt:

> Read AGENTS.md, docs/DEVELOPMENT-CONTEXT.en.md and README.en.md first. For Codex integration, also read docs/CODEX-INTEGRATION.en.md and docs/PERMISSIONS.en.md. Inspect current Git state, version, recent commits and relevant implementation rather than assuming the handoff snapshot remains current. Identify behavior to preserve and unresolved verification, then complete the task I specify, update both documentation languages and run appropriate checks. Do not restore superseded designs or automatically publish, delete releases or interrupt ongoing work based on past requests.

Start with read-only checks; do not reset the workspace to inspect it:

```bash
git status --short --branch
git log -5 --oneline
plutil -p packaging/Info.plist
```

`packaging/Info.plist` is the version source; see the [testing guide](TESTING.en.md). This document stores no live sessions, model memory or credentials. Resuming development does not restore an SSH connection or a Codex execution grant.

## Product goals and scope

- A native macOS terminal workspace, originally seeking a MobaXterm-like SSH experience. SwiftUI/AppKit, SwiftTerm and system OpenSSH support local Bash, SSH, file transfers and Codex.
- Focus on macOS terminal quality. Windows and VNC were discussed but are not in the current implementation scope. General multi-AI integration was also deferred; Codex remains the supported integration.
- Address users first: DMG installation, dependencies, first-run permissions and usage belong at the front of README; source builds and tests belong at the end. Maintain Chinese and English together.
- Credit Junli Zhang with the public GitHub profile, without an email address. Repository: https://github.com/junli-nv/MyTerm.
- Prioritize maintainability: separate UI, state, protocols and process management instead of accumulating fixes in a large callback; test meaningful behavioral boundaries.

## Important designs and their evolution

### SSH, credentials and jump hosts

SSH supports password/key authentication, OpenSSH import/export, jump chains, independent HTTP/SOCKS5 proxies, forwarding, compression, keepalive and debugging. X11 defaults off. SSH setup can accept a password or leave it blank for a later prompt; password and key selection should be clear. Editing unrelated configuration must not discard valid credential associations. A replacement entered after password rejection should be reused on subsequent connections.

The app manages credentials rather than using the system Keychain as its default store. Passwords support names, reveal and session associations; keys show references and require extra confirmation before deleting a referenced key. Preference backups can contain secrets and must retain encryption and integrity checking. OpenSSH exports must not include passwords.

Jump hosts evolved into independently managed shared definitions with names, CRUD, references and route testing. Migrate existing configurations and reuse matching route/user credentials. Equal IP addresses alone do not justify merging distinct credentials, proxies or routes. Referenced jumps must be detached before deletion. Tests must accommodate Windows and forwarding-only hosts instead of treating unsupported Unix commands as SSH failures. OpenSSH export must distinguish repeated addresses, aliases and actual references.

The SSH editor no longer offers whole-route saved jump presets. Use Choose Existing Jump Host to append individual hops or Change Jump Host to replace one, with independent jump management retained. Selecting a hop does not replace other hops or the proxy; existing references and credentials remain intact.

### Tabs, layout, input and themes

- Start at the welcome page without automatically opening a shell. Double-click saved SSH servers to connect; a single tab selection must allow its context menu without another focus click.
- Drag tabs to reorder. Edit Tab combines name, color and environment label. Saved sessions have tree groups, drag-in/out and group creation by dropping one ungrouped session onto another.
- Preserve double-clicking empty tab-bar space to maximize/restore. Keep title space compact and the bottom bar hideable. Place SFTP access at the upper right to avoid layout movement between local and SSH tabs.
- Support configurable split shortcuts, default `⌘⇧H` / `⌘⇧V`. Split only the selected pane into equal halves, preserving other ratios; local/SSH splits create the same connection type by default. Broadcast only to explicitly selected panes.
- Selection-to-copy and right-click-to-paste are important habits. Preserve tmux/vim, Chinese input, key repeat, soft-wrap copying and selection during output. Avoid global interception that breaks full-screen input or mouse protocols.
- Font minimum is 5 pt; Ctrl+two-finger gestures and `⌘+`/`⌘-` adjust in small steps. Themes include palettes, ANSI colors and opacity. Custom font-name entry and font-search controls were removed; font selection remains.
- Settings and Codex integration use vertical navigation. Small windows scroll with confirmation/cancel accessible. Language switches immediately, including system-inserted menu items. Configuration windows follow the current desktop.

The main window remains transparent to support terminal opacity. The tab/terminal separator uses a single physical pixel and needs its own opaque backing; do not fix chrome seams by disabling transparency for the entire window.

Nested HSplitView hosts can reintroduce native titlebar safe-area insets below the custom strip. Overlay the line inside the strip, ignore the duplicated top safe area on the terminal surface, and disable the system titlebar separator. Regression checks must cover adjacent geometry, not just one opaque pixel row.

### File transfers

SFTP is the file-management entry point; the separate SCP UI was removed. Preserve disconnect, reliable selection, multi-selection, context-menu download, drag/drop, recursive directories, speed, resume and detached windows. Upper-right access must not depend on expanding the bottom bar.

Existing files need overwrite/skip and batch choices, not disconnected SFTP or silently suffixed `.0` files. Overwrite and resume are distinct; preserve interrupted-transfer recovery. ZMODEM conflict/staging/resume behavior differs from SFTP and must not claim equivalent source validation.

MyTerm bundles a trzsz client; the remote needs `trz`/`tsz`. ZMODEM requires local and remote `rz`/`sz`. Use trzsz for tmux and account for jump relays. Transfer detection must neither delay ordinary echo such as a lone `*` nor break protocol detection while reducing buffering.

Do not cap inline SFTP content width while painting only the content background: widening the split can expose transparent margins. Fill the allocated pane and ignore the duplicated top safe area. Test expansion beyond the former 520pt cap, contraction and intermediate layouts. Panel-only samples are insufficient: while terminal sizing is debounced, its document retains the old width. Intersect the background exclusion with the scroll clip viewport and repaint after sizing, or the right gutter becomes transparent and appears to change divider thickness. Retain the native 1pt divider and inspect the entire boundary before and after sizing.

### History, logs and resource lifecycle

Memory scrollback and disk logs are separate. Disk logging defaults off. Sessions can override global policy; support line/capacity limits, cleanup, export and compression. History search cannot recover evicted data.

Earlier investigation found delayed PTY release for retained exited screens, UUID cleanup gaps and substantial terminal-line memory use. Fixes addressed these areas and added an estimated global history budget: default 256 MiB, shared among terminal tabs; 0 uses line limits only. This is not a process-memory hard cap and excludes current screens, images and UI. A stable sample cannot establish zero long-term leaks.

Normally exiting local/SSH tabs follow exit-close behavior; network disconnects preserve output, show status and allow R/r reconnect. External Codex/IDE `MyTerm --myterm-mcp` processes are not necessarily abandoned GUI children. Inspect parents and pipes instead of killing every process with that name.

### Codex boundaries and authorization

See the detailed [integration contract](CODEX-INTEGRATION.en.md). These are the decisions most likely to be misread from old conversations:

| Earlier design | Later decision and current constraint |
| --- | --- |
| Read-only SSH integration | Execution is supported and selected by default in the chooser, effective upon startup confirmation; uncheck for read-only |
| Always require individual confirmation | Allow Once and session Always Allow are switchable; old prompts must not override the actual UI mode |
| Fixed 10 minutes / 30 commands | Duration and budget are configurable and renewable in the running tab; do not restore old constants |
| Fixed 4096 bytes / 60 seconds / 1 MiB | New defaults are 16 KiB, 1800 seconds hard limit and 4 MiB. Keep saved settings. |
| MyTerm captures and confirms plans | Codex displays plans; MyTerm does not duplicate them, and command approval remains separate |
| Continuous SSH monitoring | Automatic background sampling was removed; task-directed multi-step execution and result retrieval remain |
| Read old output on connection | Default to subsequent tasks; reading existing output is optional at launch, not a history access boundary |
| Local Codex requires associated Bash | Start directly in a working directory with the Codex proxy, without Bash association or MyTerm MCP |
| Global sharing switch and copying session IDs | Selecting SSH establishes association and passes the ID automatically; no manual copying or redundant global revocation entry |
| One execution grant per SSH tab | Codex tabs own separate grants, quotas and reading progress; execution is serialized on the shared SSH channel |
| Force `--no-alt-screen` / take over Codex scrolling | Reverted; retain terminal-protocol routing rather than restoring obsolete display overrides |

Codex and SSH proxies are independent. Reuse login across tabs. Paths, proxies, login, external registration and SSH MCP health have separate status. MCP, macOS permissions and command approval are different layers.

Commands use an independent noninteractive channel over an authenticated SSH ControlMaster, not the interactive terminal's directory, temporary environment or tmux state. Read all output pages and validate completeness. Explain `incomplete` rather than silently ignoring it to reduce noise. `execute_command`/`command_status` default to compact results, with waiting to reduce empty polling; Codex controls its tool-call UI.

Choose SSH before creating/selecting a conversation. The initial filter uses saved-server identity, with search and All conversations available. No folder/group controls remain; legacy organization, records and cwd are retained. Successful launch records SSH usage by saved-server ID. Sequential cross-target reuse preserves explicit selection, displays target changes and never replays old commands. New names default to the SSH label, are editable and use numbered duplicates.

Management offers creation, search, SSH filtering, native Codex renaming, refresh and record removal, independently of launch selection. Management creation does not launch; removal defaults to Cancel, preserves history/files and protects open threads. Legacy entries remain under All/no association without inferred mappings.

Explicit missing history offers retry/removal/separate creation; ambiguous errors stay unverified. Refresh reads metadata only, does not persist status or change opened dates. A fixed-height banner shows current SSH/host/disconnection without resizing the PTY as state changes. Compatible v2 metadata retains pre-ssh-backup alongside existing v1 backup/cwd migration semantics.

## Diagnostics and unresolved issues

1. **Codex scrollback jumps remain a known issue.** Scrolling up during output can jump much further back. Forced scroll interception was reported to worsen it and was reverted. A later release does not prove resolution; capture buffer/mouse modes, scrolling and output timing.
2. **There is insufficient evidence that the small SwiftUI menu leaks are gone.** Earlier samples reported small leaks, distinct from large history allocations. Use isolated instances, repeated open/close cycles and sampling without disrupting user work.
3. **SSH MCP checking is not an end-to-end Codex check.** It launches MyTerm MCP and checks initialization/discovery, not Codex's Code Mode host. A user attributed one incident to a system-blocked Codex helper; not every handshake failure has that cause.
4. **Permissions cannot be permanently pre-granted in one step.** Codex helpers can prompt separately; test actual SSH integration after installation/upgrade. A failed Gatekeeper assessment alone is not a root cause. See [permissions](PERMISSIONS.en.md).
5. **Do not claim every environment is tested.** Real hosts, input methods, trackpads, third-party TUI changes and enterprise policy may require reproduction on the affected machine. Distinguish passed, untested, unreproduced and known failures.

Help → Terminal Diagnostics provides bounded, opt-in recording and readable Chinese/English summaries. Capture timing, stages, error categories and guidance without terminal text or credentials. Explanations use local rules, not a model. State missing evidence; normal EOF, a process name or one exit code alone is not a diagnosis.

## Code and verification map

| Area | Starting points |
| --- | --- |
| UI and interaction | `Sources/MyTerm/`; `TabBarDragArea.swift`, `StablePaneSplit.swift`, `WorkspaceSplits.swift` |
| SSH, jumps and export | `Sources/MyTermCore/`: `Server.swift`, `SharedSSHJumps.swift`, `SSHJumpProbe.swift`, `OpenSSHExport.swift` |
| SFTP | Core `SFTPClient.swift` / `SFTPDirectoryTransfer.swift`; UI `SFTPModel.swift` / `SFTPFileTable.swift` |
| Codex launch/association | `Sources/MyTerm/CodexLaunchActions.swift`, `CodexBridge.swift`; core `CodexConnection.swift` / `CodexThreadClient.swift` |
| MCP and execution | `Sources/MyTermCore/CodexMCP.swift`, `CodexExecution.swift`, `CodexCommandWait.swift` |
| Diagnostics | Core `CodexMCPHealthCheck.swift`, `CodexMCPDiagnosticLog.swift`, `CodexDiagnosticSummary.swift`; UI `TerminalDiagnostics.swift` |
| History/memory | Core `SessionHistory.swift` / `TerminalHistoryBudget.swift`; UI `HistoryMemoryBudget.swift` |
| Terminal patches | `vendor/SwiftTerm/MYTERM-PATCH.md` and source; update patch notes alongside changes |
| Automated verification | `Tests/MyTermCoreTests/`, `scripts/`, [testing guide](TESTING.en.md) |

## Development, installation and publishing

Follow [AGENTS.md](../AGENTS.md). Inspect the workspace first and preserve unrelated changes. Use Bash and the current machine's Python environment conventions; the original maintainer's personal paths are not requirements for other contributors.

Functional changes require code/documentation checks and validation of Debug, Release and an actual DMG copy. Run relevant regressions and report gaps. Check both languages, minimum window sizes, state transitions and initial loading. Development success does not establish installed-app correctness. Follow packaging/installation verification for app changes; documentation-only changes require no build or restart.

The original maintainer authorized installation after DMG checks but has also explicitly paused replacement during active work. Honor the latest instruction and do not extend that machine's authorization to someone else's. Commit, push, release and release deletion are separate operations; report what completed. Publish only when requested. Cleanup instructions changed over time, so a past “keep only latest” is not a permanent policy. Preserve source tags and historical changelogs; retain releases unless cleanup is explicitly requested.

After patch `.12`, increment the minor version. The project progressed through 1.x, 2.0, 3.0, 3.1, 3.2 (splits), 3.3 and 3.4. Use changelogs for historical detail rather than deriving release notes from this summary.

## Handoff snapshot (2026-10-28)

This is the local state at this handoff, not automatically updated GitHub status:

- Version source: 3.4, build 197; release-related commit `5746fd6` added readable bilingual diagnostics.
- Later documentation commits: `7f5ea57` (Codex-helper permissions) and `7ff42c2` (user-focused installation/dependencies). Before this handoff edit, local `main` was two commits ahead of cached `origin/main`; remote status was not checked online during this inspection.
- This task adds context documents and maintenance links without app behavior changes. Publishing or deleting releases was not requested for this handoff task.
- Old conversations do not automatically schedule Windows, VNC or multi-AI work. The next task comes from the next user request; unresolved issues above remain tracked.

## Ongoing maintenance

Update both languages when scope, core behavior, authorization, release workflow or known-issue status changes. Record evidence when resolving an issue rather than just deleting it. Keep transient investigation data in diagnostic reports, not here, and exclude logs and secrets. Date snapshot updates and recheck Git/version state; never silently present old snapshots as live status. README/topic guides cover usage, CHANGELOG covers version history, AGENTS covers operating rules, and this document preserves rationale and constraints easily lost across conversations.

## 2026-10-31: forwarding and Codex scrolling

MyTerm forwarding rules now start after authentication via bounded ControlMaster requests. Session-only switches never edit saved rules. Duplicate specifications share one switch. Failure preserves SSH; enabled is listener acceptance, not target reachability. External SSH-config rules remain unmanaged. Reconnect resets switches. Late replies must not revive a stopped generation.

Built-in Codex tabs use standard application wheel routing, isolated from tmux/full-screen Fast and Page settings. Fractional motion resets across buffer/routing changes and new gestures. No forced `--no-alt-screen` or global configuration changes. Real user scroll jumps remain unconfirmed; protocol regressions alone do not prove resolution. Diagnostics now include optional mouse-reporting and built-in application-routing flags, without text.

## 2026-11-04: password copying

Password management supports copying without revealing, always reading current storage rather than the reveal cache. Feedback excludes secrets. Revealed passwords use a native selectable read-only field; list buttons act independently. Focus-loss hiding remains. Tests use synthetic credentials and an isolated pasteboard.

## 2026-11-15: first-click paste

Version 3.4.7 (build 206) opts terminal views into first-mouse delivery only for right-clicks without Shift when direct paste is enabled. A paste gesture from another app must perform the action on that first click; ordinary left-click and menu activation retain native policy. Window regressions inspect exact paste bytes, bracketed framing and focus in normal/alternate mouse modes. These checks do not establish physical VS Code switching or user-specific tmux behavior. Git at task entry was `ff809e2` (3.4.6); the dated October snapshot above remains historical.

## 2026-11-26: Codex transfers and interaction investigation

Entry Git was `acf8baa`, 3.4.7 (206); this local change uses 3.4.8 (207), without publishing authorization. Codex adds bidirectional file/directory SFTP tools, explicit per-transfer confirmation, progress/cancellation and validated resume. Reuse only the current ControlMaster, without fallback login. Authorization/budgets remain association-scoped; server-configuration identity permits download resume independently of transient socket paths. See the integration guide.

A stronger paste regression reproduced the old path leaving the keyboard window inactive; the handler now explicitly activates the app, window and terminal. Actual first-event delivery and device differences still require field validation. The user again reports Codex jumping to the top during streaming trackpad scrolling, unlike iTerm. Append/protocol regressions have not reproduced this; it remains unresolved. Diagnostics now capture gesture deltas/phases/momentum, before/after viewport, history rows/trimming and clear counts, without terminal text.

The user subsequently explicitly requested pushing the code and creating the 3.4.8 Release, using the validated local ZIP/DMG and SHA256SUMS while preserving historical releases. Release notes record the proxy end-to-end failure and unresolved streaming jumps; do not describe the full regression as entirely passing.

## 2026-11-27: transfer scope and Codex history replay

Entry was `7e8bd55`, 3.4.8 (207); the new local version is 3.4.9 (208). The user initially paused installation pending a save-and-confirm step, then explicitly authorized replacement once the build is complete. Current authorization is to finish package/DMG validation, then install, validate and reopen automatically without a second confirmation; preserve the old running app until validation finishes. The user subsequently explicitly requested pushing/publishing 3.4.9 and deleting only the preceding 3.4.8 Release and assets, while retaining its source tag, historical notes and all other Releases.

Transfer tools are only for explicitly requested Mac/SSH-host copies. Remote development edits/tests directly on authorized SSH; scripts, patches and here-documents are not local-file uploads. One shared scope feeds startup, MCP initialization and tool descriptions to avoid requiring source downloads.

Two user metadata captures confirm CSI 3J clears normal-buffer history and resets a scrolled reading viewport while mouse reporting is off. Built-in Codex now briefly retains a reading image and small content anchor, keeps parsing clears/replay, preserves wheel-row intent and restores after matching. An unmatched hold is bounded to two seconds before choosing the nearest available position. Input/terminal clicks and buffer switches release it. Images/anchors stay in memory, outside logs/exports; diagnostics add a holding flag. Never commit original diagnostics or real session details. Replay regressions do not replace physical trackpad acceptance; distinguish the confirmed mechanism from field validation.

## 2026-11-27: selection regression audit and release validation

Entry Git was `a96145c`, published 3.4.9 (208). The current local change is 3.4.10 (209). The user initially paused replacement while isolated Debug/Release/DMG copies were validated. After the complete results were reported, the user explicitly authorized installation, pushing the code, publishing 3.4.10, and deleting only the 3.4.9 Release/assets. Preserve the 3.4.9 source tag, historical notes and all other Releases. This authorization applies to this release operation, not future upgrades or publications.

The reported gap combines tmux copy-mode paging/scrolling with progressive double-click and clipboard output. Existing native-wrap selection and tmux/less copying checks covered the components separately. Retain the new synthetic real-tmux capture and old-fails/new-passes evidence. Coordinate redraws can leave missing or stale wrap metadata; explicit alternate-screen token/logical-row selection uses bounded visual continuation evidence without changing buffer flags. Exact-edge hard breaks remain ambiguous; keep screen-line copy. Blank-glyph delimiters include Braille blank and Hangul fillers, while emoji joiners stay part of tokens.

The audit also found mouse options, font/history persistence and group dialog/drop checks restricted to Debug smoke. They now run in the shared window suite, including Release and DMG. The full runner records pending/blocked suites and optionally continues independent checks after failures without hiding a failing exit. See the bilingual selection matrix for scope and manual boundaries; the results do not establish exhaustive platform or device combinations.

The expanded run found a harness deadlock when promoted NSItemProvider checks entered from a main-queue callback. The window-check launcher now uses a run-loop timer, allowing main-queue completions to run without weakening assertions. The proxy failure was reproduced with a PATH wrapper that overrides proxy environment variables; explicitly choosing the app-default CLI passed HTTP and SOCKS5 synthetic checks. Select the proxy-test CLI explicitly and retain its identity in the full summary; do not change user wrappers or rewrite historical failed results.

The remaining Debug-only app-smoke entry (welcome page, About panel and PTY/session smoke) is also promoted to Release. Packaging and actual-DMG verification run it alongside window checks; the full runner executes the same suite set in both configurations. Wide-character gaps in coordinate-painted rows and 22 rendered blank separators are now explicit cases; native trailing spaces remain intact.

One Release SSH/tmux run timed out waiting for the normal-exit callback after two reconnects. Six subsequent real integration runs with added process-state diagnostics passed. The cause remains unconfirmed; no PTY lifecycle fix is claimed. Preserve the failed run and report it even if the final suites pass. Installation was still paused at that checkpoint.

Final focused selection checks also cover row drag across repainted records, keeping hard boundaries and removing inferred redraw padding per logical row. Selection-only wrap overrides can reject stale flags without changing the buffer. Trust native explicit-LF provenance before visual inference, so pristine exact-width hard breaks remain separate. Programmatic ranges/select-all reset token/logical mode; screen-line copy and native trailing spaces remain intact.

Full packaging also exposed a tab-menu edge-check failure. The fixture now resolves the live view after switching tabs, scrolls the test point into its visible bounds, tracks end notifications only for the menu under test, and requires a matching close notification. Failure messages retain open/survival/end, focus and attachment state. Keep the earlier failed log rather than treating a rerun as an explanation. Core-check freshness is now guarded by Swift source timestamps; final core runs must be rebuilt for their configuration.

Pre-install validation snapshot: 3.4.10 (209) passed all ten full suites in Debug and Release, including X11, plus package/actual-DMG window and startup-smoke checks, signatures and bundle comparison. ZIP/DMG checksums were verified. The installed/running app and `dist/MyTerm.app` remain 3.4.9 (208) under the installation hold; no push or publication was performed. Earlier SSH exit-timeout evidence remains open, despite six focused repeat passes and final full-suite passes. This local result does not establish physical-device, Intel or minimum-macOS acceptance.

The authorized upgrade installed 3.4.10 (209) from the validated DMG, verified the installed bundle and `dist/MyTerm.app` against the release app, and reopened `/Applications/MyTerm.app`. Installed window/MCP checks passed; the additional installed startup-smoke check is retained with the release validation logs. The publication uses the same tested application binary; updating the bilingual release notes only regenerates and revalidates the DMG container.

## 2026-12-03: single-click token selection

Entry main fast-forwarded cleanly from 1ecf6ca to ee9e83b, retaining the user's authorship and Apache-2.0 changes. Version source advances from 3.4.10 (209) to local 3.4.11 (210). The user explicitly wants a single completed click to select an entire whitespace token while preserving first-double-click token selection and repeated-double-click logical rows. This is not a new preference. Selection-to-copy remains controlled by its existing setting.

The macOS view offers an opt-in single-click path after link/mouse routing and before semantic prompt-click routing. MyTerm enables it; other SwiftTerm hosts retain the default. Single-click selection must not arm double-click row expansion. Plain press anchors character selection so the first drag cannot lose initial cells or inherit word/row mode. Shift extends existing ranges; when remote mouse reporting owns clicks, Shift still permits local selection. Command-click links retain their route. Ordinary inactive-window left-click activation policy remains native.

The complete single-click regression first fails on the preceding implementation, then checks text and clipboard along with normal/alternate buffers, drag direction and hard/soft wraps, mouse protocols, Shift, copy disabled and links. It is part of the shared Debug/Release/DMG/installed clipboard suite. Earlier tmux, replay, paste and keyboard regressions remain required. Current project instructions authorize local installation after validated packaging; publishing or release deletion is not part of this feature request.

Final local validation: 3.4.11 (210) passed all ten full suites in both Debug and Release, including X11, plus actual-DMG, signature, bundle-content and checksum checks. Installation from the validated DMG reopened `/Applications/MyTerm.app`; installed window/MCP/smoke checks passed, and `dist/MyTerm.app` matches the installed/release bundle. Prior-implementation failure, fixed-implementation success, full logs and hashes are retained in `dist/validation/3.4.11/`. Source changes remain uncommitted; no push or publication was performed. Only the current local release package is retained after verified installation. Physical mouse/trackpad timing, user-specific tmux configurations, Intel and minimum macOS remain unverified; the earlier intermittent SSH exit-callback timeout remains unexplained.

The user subsequently explicitly requested pushing and creating the 3.4.11 Release. Publish the same validated ZIP/DMG/checksums and bilingual notes without rebuilding the app; preserve existing Releases, assets and source tags. Verify remote main/tag commit identity and downloaded asset hashes after publication.

## 2026-12-03: single-click tokens, double-click logical rows

Entry Git is 1815e97; 3.4.11 (210) was pushed/published and its downloaded assets verified. The user chose single-click tokens and first-double-click logical rows while retaining character dragging and Shift extension. The planned local version is 3.4.12 (211). The user explicitly requests pushing/publishing this version and, after verification, deleting only the 3.4.11 Release/assets while retaining its source tag, historical notes and other Releases. Current project instructions authorize automatic installation after DMG checks.

Direct double-click rows are tied to the single-click-token host policy: MyTerm no longer depends on a prior range. Generic SwiftTerm hosts without that policy retain their existing token/progressive-double behavior. Token/row extraction, coordinate-redraw fallback and copying rules remain consistent. Shared gesture checks use the new requested interactions while retaining token, row, clipboard and hard-boundary assertions.

This validation retains three failure classes: Debug SSH/tmux reconnect timed out waiting for normal-exit notification; another Debug run dismissed a tab menu prematurely (key=false; two focused runs on each old/new app passed, cause unconfirmed); Release PTY cycle 70 received the complete END output but no exit notification (running=false, PID retained, fd=-1). The identical Release core binary then passed three consecutive runs, each including 100 lifecycle cycles; another full Release run again hit the SSH exit-notification timeout. PTY lifecycle code is unchanged in this task. A shared cause for the two exit-notification failures remains unproven. No fix is claimed and passing reruns do not erase failure evidence.

The first installed-window check also dismissed a menu prematurely with key=false and active=false; installation rolled back to 3.4.11. The menu suite targets inactive tabs within an active window, but previously initiated asynchronous activation only at the outer loop without awaiting completion. Each context gesture now waits for and asserts application activation/key-window focus, retaining all menu-survives-release and normal-end assertions. This is not a claim to have fixed production menu logic. Rebuild and repeat Debug/Release/DMG/installed validation after the fixture change, retaining old-package identities and failure logs as evidence.

Final snapshot: after the focus-precondition change, Debug and Release each passed all ten full suites including X11, followed by successful rebuilt-package and actual-DMG checks. Installation from that DMG reopened 3.4.12 (211) at `/Applications/MyTerm.app`; installed window/MCP/smoke checks passed and release/installed/dist bundles match. Only the current local release package remains; old-candidate identities and all failure logs are retained in `dist/validation/3.4.12/`. The intermittent exit-notification failures remain unexplained; physical devices, user tmux configurations, Intel and minimum macOS remain unverified. Under this request, push/publish and verify downloaded new assets before deleting only the 3.4.11 Release/assets; preserve its source tag and other Releases.

## 2026-12-03: configurable text-selection gestures

Entry is b98bd4f, published/installed 3.4.12 (211). The user explicitly wants the current policy and the 3.4.10 policy in Settings → Terminal Behavior, not the 3.4.11 policy. Keep single-click word/double-click line as the default; the other preset clears on ordinary single click, selects a word on first double-click, and its logical line on another double-click of that word. Use behavioral labels rather than version numbers or independent conflicting switches. The planned local version is 3.5 (212), respecting the .12 patch limit. The user requests unified regression checks, without requesting a push/publication or deletion of further Releases.

Persist presets in mouse.textSelectionMode, fall back to the current policy for missing/unknown values, and include the key in preference backups. Every terminal reads it at the next press. Policy changes reset progressive double-click state so an old-policy word cannot prematurely expand into a row. Preserve fixed character-drag anchors and wrap handling rather than restoring old defects. Both presets use isolated preferences for the same tmux/selection/clipboard checks. Bilingual minimum-size settings checks click all seven pages and verify terminal behavior after native popup actions. Unified validation rebuilds matching core checks/apps from final sources, then checks Debug, Release, actual DMG and installed app. Earlier intermittent PTY/SSH exit-notification failures remain unexplained.

The first full Release run failed TerminalPasteCheck’s key-window assertion after its paste-byte and firstResponder assertions passed. This path is unchanged in this task and passed in the same round’s Debug, packaged Debug/Release and actual-DMG checks; the cause remains unconfirmed. Retain `dist/validation/3.5/full-release/window-controls.log` and repeat the full suite against the identical Release binary without skipping or weakening assertions. No fix for this intermittent observation is claimed.

Final local snapshot: 3.5 (212) passed unified Debug 10/10 and full Release rerun 10/10, including X11, plus packaged Debug/Release, actual-DMG and installed window/MCP/smoke checks. Installed from the validated DMG and reopened `/Applications/MyTerm.app`; release/installed/dist bundles match, with running version and source/resource hashes verified. Only the current local package remains. The unified report, first paste-focus failure and final passing logs are retained in `dist/validation/3.5/`. No commit, push, publication or existing GitHub Release deletion was performed. Physical devices, user tmux configurations, Intel and minimum macOS remain unverified; earlier exit-notification intermittency remains unexplained.

## 2026-12-03: compact selection popup and public-key copying

Continue on the uncommitted 3.5 selection-preset changes; installed app was 3.5 (212), while Git remains b98bd4f. The user requests a shorter selection popup and a Copy Public Key action like password management. Advance the local version to 3.5.1 (213), without inferring new push/publication authorization. Use a fixed 200pt popup with short “Single-click words”/“Double-click words” labels and full rules below; retain stored values. Add an independent copy action beside View Public Key, reading the latest matching .pub file and preserving complete contents with result feedback. Read failures leave the clipboard unchanged. Copying does not require opening the viewer first.

The width check fails on the prior layout. Checks cover actual width/title fit at minimum and larger sizes in both locales, with synthetic snapshots. Public-key checks assert UTF-8, comments, line endings, latest-file contents and clipboard preservation on missing/unreadable files, then exercise the actual button action. Preserve the existing two-preset selection, key-reference/deletion-consent and settings-navigation checks.

Public-key copying uses an independent native button with the same target/action pattern as existing native settings controls. Checks press that actual button and assert exact clipboard contents, visible bounds and localized labels. Disable automatic content-size derivation on the synthetic key-settings host and assert the requested window size; long session associations still exercise list scrolling, preventing content-driven window expansion from producing misleading layout passes.

Unified checks reported menu/paste focus failures. A read-only macOS console check then confirmed a locked session, preventing GUI activation. Temporary launch/paste-wait experiments were reverted; production focus logic is unchanged. Add a shared desktop-availability check: the window entry and unified runner record locked/unavailable desktops as blocked with nonzero exit status, retain logs and continue independent non-GUI checks. Do not treat unavailable environments as passes or product regressions. The user subsequently confirmed unlocking; verify availability before restarting checks.

Final local snapshot: 3.5.1 (213) passed unlocked Debug 10/10 and installed-path Release 10/10 including X11, plus packaged Debug/Release, actual-DMG and installed window/MCP/smoke checks. Release/installed/dist bundles match; source/resource/harness hashes and artifact checksums passed, and `/Applications/MyTerm.app` reopened. Retain two independent Release menu-focus failures after unlocking; the full installed-form run passed after quitting the old GUI, without establishing a cause or claiming a production fix. Cache screenshots omit some system-composited titles; control values/size/action assertions separately verify them. Logs, screenshots, prior-layout failure and final report are in `dist/validation/3.5.1/`. Only the current local package remains, with no commit/push/publication or GitHub Release changes. Physical devices, user tmux configurations, Intel/minimum macOS and earlier exit-notification intermittency remain acceptance/investigation boundaries.

The user subsequently explicitly requested pushing the current changes. Commit and push code only, without creating or deleting GitHub Releases. Retain the validated local 3.5.1 (213) package and all regression records; do not rebuild the app.

The user subsequently explicitly requested a new Release and removal of the preceding one. Verify that the preceding Release is 3.4.12. Publish 3.5.1 using the same validated ZIP/DMG/checksums. Consolidated GitHub notes cover the not-separately-published 3.5 selection presets and 3.5.1 UI/public-key changes, retaining known failures and acceptance limits. Verify downloaded new assets and remote commit/tag identity before deleting only the 3.4.12 Release/assets; preserve its source tag, historical notes and other Releases. Do not rebuild the app.

## 2026-12-06: stuck Codex execution cancellation

The user reported running after timeout, ineffective repeated cancellation and cleanup commands rejected as already running. A live thread was blocked in CodexCommandProcess read while the SSH master retained the write end; isolated loopback SSH reproduced finalization waiting for remote completion after the per-command client exited. Use a single worker owning nonblocking reads and bounded output draining; observe local child exit before releasing scheduler occupancy. Preserve SIGKILL escalation after one second and add Force Stop Current Command / cancel_command(force=true), including escalation after earlier cancellation, without ending the master connection. Cancellation still reports incomplete output and remote_process_state=unknown; renew authorization before recovery commands in that association. Shared window regressions use the real bridge and loopback SSH to check queuing, output isolation and continued master usability. Advance to 3.5.2 (214) for local repair/installation validation; no push or publication authorization is inferred. Actual Windows SSH servers and physical force-stop gestures remain field checks. The earlier intermittent PTY/SSH normal-exit notification issue is not established as the same defect.

Final local validation: Debug full 10/10 and installed-path Release full 10/10 passed, both including X11; Release core 39 checks and the shared window/cancellation/MCP/smoke checks passed in packaged Debug/Release, the actual DMG copy and the installed app. Installed and reopened 3.5.2 (214) from the validated DMG; installed/release/dist bundles match and ZIP/DMG checksums pass. Logs, baseline failure, source hashes and runtime-path evidence are in `dist/validation/3.5.2/`; only the current local installer package remains. Code is uncommitted/unpushed and GitHub Releases are unchanged; the field-validation limits above still apply.

The user subsequently explicitly requested a push and new Release. This authorizes publishing 3.5.2 using the validated ZIP/DMG/checksums above, checking remote commit/tag identity and downloading published assets for verification. Preserve all existing GitHub Releases, assets, source tags and historical notes. Do not rebuild or replace the validated installed app.

3.5.2 is published as the latest stable [GitHub Release](https://github.com/junli-nv/MyTerm/releases/tag/v3.5.2), with its source tag pointing to `d647873`. All three downloaded assets match the validated local originals; all five preceding Releases and their assets are preserved. Publication did not rebuild or reinstall the app. Verification is recorded in `dist/validation/3.5.2/publication.json`.

## 2026-12-06: Codex flicker, misalignment and ghosting (3.5.3 build)

The user supplied diagnostics, clarified visual flicker/misalignment/ghosting, requested thorough GitHub research before a complete repair, and explicitly prohibited closing/replacing the running MyTerm this iteration. Await a later installation instruction; this overrides the generic automatic-install workflow. Preserve installed/dist/MyTerm.app 3.5.2 (214). Version 3.5.3 (215) is build/validation only, without inferred push or publication authorization.

Confirmed Codex 0.174.0 includes upstream #63196; compared Ghostty rendering, SwiftTerm architecture, iTerm2 history-clear policy and WezTerm input following. Real-window checks on the previous implementation proved a two-row lifecycle PTY resize and partial synchronized frames exposed by forced AppKit drawing. Reserve fixed execution control/status rows with user-opened full Details. CoreGraphics retains a bounded foreground frame and Metal waits for commit while parsing/input continue. Reading protection restores after synchronized commit and destination availability. Details remains fully scrollable/selectable/copyable and never opens automatically; approval/cancellation semantics stay intact. Diagnostics add view/window point dimensions and live-resize state. See [display compatibility](CODEX-DISPLAY.en.md) for sources and the regression matrix.

A real CLI with isolated configuration and synthetic long history makes no model calls; its multi-height synchronized output is replayed through MyTerm with exact RGBA checks and every one of 160 markers required exactly once. Checks run in the shared Debug/Release/actual-DMG window script. Physical interaction, real long sessions, Intel/minimum macOS and very large high-DPI displays remain field checks; the older PTY exit-notification issue remains separate.

The user subsequently explicitly requested the whole process, allowed closing the running MyTerm, and requested a push/new Release after full regression. This supersedes this iteration’s earlier no-close/no-replacement hold: complete Debug/Release/actual-DMG/installed validation and publication under the project workflow, quitting only the GUI while preserving external MCP adapters. The first full suite found a stale Details-button locale; an additional continuous-sync test found the candidate could stay on an old frame. Preserve both failures and fix them without dropping assertions. Continuous frames advance on real display demand at the next safe boundary while unpainted batches still reuse a bounded image.

Final local validation: 3.5.3 (215) passed Debug 10/10 and installed-path Release 10/10, both including X11; rebuilt Release core checks passed 39/39. Packaged Debug/Release, the actual DMG copy and installed window/MCP/smoke checks passed. Installed from the validated DMG, with identical release/installed/dist bundles, and reopened `/Applications/MyTerm.app`. Real Codex CLI 0.174.0 synthetic replay passed exact partial-frame RGBA and 160 unique-history-marker checks. Original geometry/frame failures, candidate locale/continuous-frame failures, final logs, hashes and environment limits are retained in `dist/validation/3.5.3/`. Only the current local release package remains after successful installation. Publish these same validated ZIP/DMG/checksums without rebuilding; preserve all six preceding GitHub Releases and their assets. The field-validation limits above and older exit-notification intermittency remain unchanged.

3.5.3 is published as the latest stable [GitHub Release](https://github.com/junli-nv/MyTerm/releases/tag/v3.5.3), with source tag `v3.5.3` pointing to `653dfa4`. All three downloaded assets match the validated originals; all six preceding Releases and their assets are unchanged. Publication did not rebuild or substitute the installed app. Verification is recorded in `dist/validation/3.5.3/publication.json`.

## 2026-12-06: conversation-first setup, optional folders and missing history (3.5.4)

Entry baseline was `874abe8`, published 3.5.3. The user approved conversation-first setup with optional folders, removal of the legacy all-history picker, deleted-history handling, full regression and aligned Chinese/English documentation. The local version is 3.5.4 (216); no commit, push or publication was requested or performed this iteration.

The chooser initially shows all conversations, with explicit new/continue intent; SSH changes never overwrite selection. Folders only organize records: removal ungroups conversations, retaining open tabs, records and original cwd. Removing one conversation still protects open threads. Removal actions are separate and default to Cancel. Loading v1 pins original cwd; the first v2 write retains exact legacy backup bytes. The old default still named Default becomes Ungrouped; renamed defaults remain folders. New chats have independent directories and organization never moves files. A matching 32 MiB read/write index limit accommodates normal migration growth; oversized encoding fails before backup/replacement and preserves the original.

Only recognized explicit thread/read not-found responses become missing, offering retry, entry removal and explicit separate creation. Permissions, proxy/timeouts and unknown failures stay unverified, without deleting or replacing history. Retain prior-implementation failures for destructive group removal, raw missing-launch errors and mismatched index-size limits. Shared window checks press actual bilingual buttons, menus and confirmation dialogs and assert persisted results/cwd; rendering/navigation alone is not treated as functional validation.

Regression also demonstrated PTY finalization stuck after a lost exit event. EOF now attempts nonblocking reaping, with one launch/PID-isolated retry if not waitable yet. Cancel/restart preserves the new child, complete output, exact status and a single callback. Retain deterministic old failure and fixes in both configurations, without asserting that every historic SSH exit timeout shares this cause. Fixtures now share the configured CLI path and handle owned-child cleanup races. X11 retries only recognized incomplete BadWindow/BadDrawable snapshots, preserving bounded complete-tree appearance/disappearance assertions and fatal handling of unknown errors.

Final validation: production-source Debug full 10/10 (only harness/docs changed afterward), current installed-path Release full 10/10, both including X11; 40 final core checks. Packaged Debug/Release, actual DMG, installed window/MCP/smoke, signatures, bundle-content comparisons and checksums passed. Installed from the validated DMG and reopened `/Applications/MyTerm.app` at 3.5.4 (216); release/installed/dist bundles match. Keep only the current local package; superseded identities, failures, final logs and source hashes remain in `dist/validation/3.5.4/`, including `AUDIT.md` and `audit.json`. Temporary wake assertions were released without changing system settings.

Retain an unconfirmed observation: one full installed run reported that a context click did not select its target (`installed-complete-full/window-controls.log`). Targeted checks on the identical app and 3.5.3 passed, then the same app/assertions passed the complete rerun. Menu-related production sources are unchanged; cause remains unconfirmed and no fix is claimed. Earlier X11 query, fixture cleanup and locked-desktop failures remain recorded and do not replace final passes. Real user histories, cross-computer migration, other CLI error formats, physical trackpad/IME combinations, Intel and minimum macOS remain field checks.

## UI workflow: prototype before implementation

The user found management incomplete in 3.5.4 and rejected changing the SSH-first order. They require a visual prototype and explicit confirmation before any future UI implementation, avoiding full regression costs before design agreement. Preserve “select SSH → create/select conversation → review and launch”; optional grouping does not change that sequence. That phase produced independent prototypes with visible management actions. The user subsequently approved the no-group simplification and implementation described below. The gate is recorded in both AGENTS.md languages. Use lightweight layout/interaction checks for prototypes, without modifying/replacing the app or pushing/publishing.


## 2026-12-06: approved SSH-first simplification (3.5.5)

The user reviewed the six no-group prototype images in Downloads and explicitly requested implementation, satisfying the AGENTS.md prototype gate. Restore SSH-first launch, remove manual grouping controls and organize conversations by saved SSH identity while retaining legacy data. Version 3.5.5 (217) has completed validation and local installation; no push or publication has occurred. Interaction checks exposed disconnected SSH leaving Start enabled; target-state observation was added and failure/fix evidence retained. Full validation status belongs to the final audit.

Additional confirmed findings: management follows the approved four-column name/last-SSH/last-opened/status layout, checking actual visible rows and column bounds; hidden cache rows are not filter results. Packaging again exposed NSWindow retaining focus. An isolated remount test reproduced the previous TerminalContainer failing to rearm focus; rearm only on remount when the window has no actual input responder, retaining existing editors and other panes. Before/after remount evidence is retained. Other causes of prior early menu closures remain unconfirmed.

Final delivery: current-feature Debug full 10/10 and installed-path Release full 10/10, both including X11, with 40 core checks in each configuration. Packaging Debug/Release, the actual DMG copy, installed window/MCP/smoke and native CLI resume checks passed. Installed from the validated DMG and reopened `/Applications/MyTerm.app` 3.5.5 (217). Running path/version, release/installed/dist contents, ZIP/DMG checksums and 460 build-input hashes agree. Only the current local release package remains; the temporary awake assertion was released without changing system settings. Logs, source hashes, original failures, before/after reproductions and final audit are retained under `dist/validation/3.5.5/` (`AUDIT.md`, `audit.json`). No commit, push or publication occurred. The remount focus defect was reproduced and fixed, but earlier immediate menu closures are not proven to have the same cause; passing final checks does not establish a fix for all prior menu issues. Real histories/cross-computer migration, other CLI error formats, real Windows SSH, physical trackpad/IME, Intel/minimum macOS remain field acceptance boundaries.

The user subsequently explicitly requested a push and new Release. Publication of 3.5.5 is now authorized using the validated ZIP, DMG and checksum file, without rebuilding or replacing the installed app. GitHub notes also cover missing-history handling, migration backups and PTY finalization changes since the last formal 3.5.3 release, while preserving historical version notes. Retain all seven existing Releases, their assets and source tags. Verify the remote commit/tag and download all new assets for checksum comparison after publication.

3.5.5 is now the latest formal [GitHub Release](https://github.com/junli-nv/MyTerm/releases/tag/v3.5.5). Source tag `v3.5.5` points to `2efa5c8`. All three published assets were downloaded and their hashes match the validated originals; all seven earlier Releases and their assets are unchanged. Publication did not rebuild or replace the app. Commit checks removed one extra trailing blank line from a Swift file; all other source bytes and behavior are unchanged. Formatting proof and publication verification are retained in `dist/validation/3.5.5/publication-formatting-only.json` and `publication.json`.

## 2026-12-07: jump-server requirements

The user requested server-side jump prerequisites. This iteration changes Chinese/English documentation only, without UI, code or installer changes. README links to the bilingual SSH-JUMP-HOSTS guide covering per-hop networking/authentication, forwarding restrictions, effective server settings and troubleshooting. Clarify that Test Connection does not guarantee onward forwarding and forwarding-only jumps need no shell, agent forwarding or root login. Checked against official OpenSSH documentation and current probe code. No user server settings are changed; no push or publication is inferred.

## 2026-12-11: optional terminal selection on left drag (3.5.6)

Implementation followed approval of the Settings prototype. The preference defaults off, applies to the next gesture, and persists in preferences and backups. With mouse reporting active, hold an unmodified left press until it resolves as a click or a drag. On click release, send the protocol reports together. A drag across the threshold starts local character selection at the press. Screen-buffer changes cancel a pending gesture. The existing copy-on-selection preference controls the clipboard. Vim, tmux, built-in Codex, and shell-launched Codex use the same drag policy. Preserve existing wheel routing and modified gestures. The user guide also documents Vim’s `:set mouse=`.

## 2026-12-20 SSH execution settings and recovery (3.5.7)

SSH defaults, launch overrides and live grants are separate. Preserve old timeout values for command and transfer caps. Require terminal status and delivery of retained output before independent queries. Remote completion remains unknown after timeout. Manual stops require user resumption. See [Codex integration](CODEX-INTEGRATION.en.md).

Automatic SSH tries the key first, then reuses the saved password or prompts. Successful remembered changes update the same entry. Never use terminal text to decide whether to resubmit a password. Only the local OpenSSH diagnostic channel can signal key exhaustion before a challenge. Preserve credentials on cancellation.

## 2026-12-28 · MyTerm 4.0

The user approved the prototype and testing for 4.0 (220). The initial validation was isolated from the running 3.5.7. See the build 221 entry for the revised installation window.

New and resumed SSH conversations share versioned MyTerm instructions that preserve explicit user restrictions. Execution replies include advisory `next_action` values. The bridge still enforces grants and pagination. Exit code 124 or timeout text in output alone does not indicate a MyTerm hard timeout.

Execution tabs default to one authenticated loopback App Server per tab. Verify read-only sandbox, thread ID and directory before native CLI resume. Acknowledged turn/start.toolOutput advances only the matching job cursor. No automatic retries on lost acknowledgement. Initialization failure falls back to polling. Up to three explicitly independent jobs share one grant. The real CLI with a simulated provider and loopback SSH accepted more input while two jobs ran, received results and answered a structured question. Live model, production cluster, physical keyboard and macOS notification behavior remain unverified.

MyTerm 4.0 adds opt-in remote redirection via `remote_file` and `remote_summary`. Filter existing logs on the host. For finished jobs `discard_output` waives remaining pages while preserving the actual cursor and unread status. This cannot undo network traffic or cancel a remote job. Regression checks cover reading one page of 4 MiB, skipping 255 pages, continuing under the same grant and preserving remote stderr and exit status. Isolated Debug bridge and loopback SSH checks covered these cases. Output mode selection by a live model on an actual cluster is still unverified.

The isolated Debug and Release suites and the packaging checks on Debug, Release and a copy from the mounted DMG passed. The previous input handler left a reading image over a text-service commit during partial replay. The shared regression now verifies both the viewport and committed bytes. Password and proxy checks resolve the selected configuration directly to avoid stale scratch builds. No replacement or publishing occurred.

### 4.0 build 221 · transfer receipts

Build 220 is superseded. A pending transfer snapshot contained an empty error field. The adapter treated it as a bridge failure and dropped the job ID. Keep structured job states, including failures. Match active requests only within a grant, use transfer_status without a job ID for recent records in this association, and send only counts and state in background transfer results. The original empty-error response reproduced through the stdio adapter. The fixed isolated fixture passed with a full history, real loopback uploads/downloads, simulated approval, failure details and synthetic model responses. The user subsequently authorized immediate replacement after validation. Debug and Release passed the full regression suites. A tab menu check failed to acquire focus during the first packaging run. The full rerun passed unchanged.

After desktop unlock, the build 221 DMG and installed copy passed the shared window, transfer and MCP checks. The installed app was reopened and matched both the release and development bundles. Live cluster and model behavior still require separate verification.

## 2026-12-28 · MyTerm 4.0.1 (222)

Build 221 sliced the CLI arguments before the sandbox flag. The association and tool approval overrides came later, so the background adapter queried execution access without its tab identity. Both launch paths now use complete shared MCP configuration and add sandbox options separately. The background check reproduced the missing binding before the fix. It calls the adapter through the actual App Server and clicks Renew on a new tab and a restored thread. Preserve the separate unbound adapter and per-tab permission checks.

The Debug and Release suites passed, including real XQuartz checks run separately for Debug. The DMG copy and installed app passed the shared authorization regression. The installed 4.0.1 app was reopened and matched the staged bundles. The SSH fixture is local and provider responses are synthetic. No live cluster or production model was used.

## 2026-12-29 · MyTerm 4.0.2 (223) · Installed

Renew and Apply & Renew reset the duration and budget of a live grant while keeping active, queued and pending tasks. A soft timeout only reminds you. A higher hard cap extends current work from its original start time. A lower cap affects new tasks only. Expiration still stops execution. Cancellation results include `cancel_reason`.

Debug and Release suites passed, including a separate Debug XQuartz run. The DMG copy and installed app passed the shared window checks. The installed app reopened and matched the release and development copies. SSH tests used loopback and simulated model responses. Live clusters and production models were not tested.
