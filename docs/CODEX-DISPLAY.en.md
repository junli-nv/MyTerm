# Codex display compatibility

[简体中文](CODEX-DISPLAY.md) · English · [Codex integration](CODEX-INTEGRATION.en.md) · [Testing](TESTING.en.md)

## Sources reviewed

This work compared Codex 0.174.0's Rust/Ratatui implementation with public terminal-project sources. It did not change Codex configuration/production launch arguments or run private user sessions in other terminals.

- [Codex #63196](https://github.com/openai/codex/pull/63196) groups history clear/replay into one synchronized update and retains the preceding frame during stream consolidation. Local inspection confirmed its inclusion in 0.174.0; the [older #25622 report](https://github.com/openai/codex/issues/25622) alone does not establish the current cause.
- The [0.174.0 terminal implementation](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/tui/src/custom_terminal.rs) and [TUI scheduler](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/tui/src/tui.rs) show how resize, history replay and synchronized commit interact.
- [Ghostty's renderer](https://github.com/ghostty-org/ghostty/blob/main/src/renderer/generic.zig) checks synchronization at the actual rendering entry; its [official guide](https://ghostty.org/docs/help/synchronized-output) explains the complete-frame contract shared by applications and terminals.
- [SwiftTerm's rendering architecture](https://github.com/migueldeicaza/SwiftTerm/blob/main/io-next-steps.md) separates model mutation from completed snapshots. This patch keeps the current engine and repairs its macOS drawing entry without a wholesale architecture upgrade.
- [iTerm2's CSI 3J permission discussion](https://gitlab.com/gnachman/iterm2/-/issues/9275) documents version/setting differences in history clearing. The user's iTerm2 preferences were not read and cannot explain a particular session. MyTerm continues honoring CSI 3J so complete replays do not accumulate duplicate history.
- [WezTerm's input-follow documentation](https://wezterm.org/config/lua/config/scroll_to_bottom_on_input.html) describes the distinct input-to-bottom policy; ordinary history scrolling, input following and application mouse protocols remain intact.

## MyTerm invariants

The execution bar reserves a single fixed-height row above the terminal. Running/completion/queuing/approval/budget exhaustion/revocation must not change the terminal grid. User window/font/split changes still resize normally. Details is a user-opened read-only panel with target/reason and the complete scrollable/selectable script, preserving LF, tabs, quotes, Unicode and trailing newlines. Approval/rejection/cancellation remain in the existing tab; details never opens automatically or changes authorization semantics.

Parsing, input and mode queries continue during synchronized output. CoreGraphics retains one completed visible foreground image so platform-forced drawing cannot expose partial cells; it never clones all history, persists images or composites the theme background twice. The image is bounded to 16M pixels; very large high-DPI displays may downsample only the temporary held image, with native resolution preserved for normal text. Consecutive frames without an intervening actual draw reuse the held surface. Display demand advances it at the next safe frame boundary, so continuously synchronized output needs no idle gap and cannot remain on an obsolete image. The surface is released promptly after commit. The protocol watchdog and real resize release the hold. Metal checks synchronization before acquiring a new frame.

CSI 3J still clears real history. Existing reading protection restores after synchronization commits and the requested destination exists, without clamping queued wheel intent to a partial replay's end. Explicit bottom intent follows the new end. Ordinary clears and alternate-screen transitions retain their semantics.

Diagnostic metadata adds view/window point dimensions and live-resize state to distinguish host layout from user dragging. It still excludes input/output text, credentials, hostnames and configuration. Archives contain no raw PTY stream and cannot replay private sessions byte for byte; automated checks generate independent synthetic data.

## Validation and limits

`CodexDisplayCheck` and `CodexReplayCheck` run in the shared Debug/Release/DMG window entry. Failures on the previous implementation retain the two-row lifecycle resize and forced-draw partial frame. Fixed checks assert actual terminal dimensions, pixels, full-script copying, long-text scrolling, input, alpha, 120 coalesced frames, timeout and actual Metal presentation. Performance logs are environment-specific measurements, not cross-device frame-rate guarantees.

`python3 scripts/codex-resume-check.py /path/to/MyTerm.app --display-check` uses the real CLI, isolated CODEX_HOME, a temporary synthetic long conversation and loopback mock provider across several height changes. Actual bytes split at synchronization boundaries and normal PTY chunks are replayed through MyTerm; every RGBA byte must remain unchanged during incomplete frames and all 160 history markers must occur exactly once. The shared window script runs this check. Only this isolated test process uses `--no-alt-screen` for inline-history coverage; production arguments stay unchanged. It makes no model requests, reads no private history and connects to no user server.

Real user long sessions, Codex inside nested tmux/screen, physical trackpad/IME combinations, Intel, minimum macOS and very large high-DPI displays remain field checks. The earlier intermittent PTY/SSH normal-exit notification issue is not established as the same display defect.
