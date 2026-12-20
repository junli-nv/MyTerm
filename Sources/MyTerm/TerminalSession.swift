import AppKit
import SwiftUI
import SwiftTerm
import MyTermCore
import Combine

final class TerminalSession: NSObject, ObservableObject, Identifiable, LocalProcessTerminalViewDelegate {
    weak var codexExecutionBridge: CodexBridge?
    var codexTargetSessionID: UUID?
    var isCodexSession = false {
        didSet { terminal.usesApplicationScrolling = isCodexSession }
    }
    var codexThreadID: String?
    private(set) var inputGeneration = UUID()
    let forwarding = SSHForwardModel()
    let id = UUID()
    let startedAt = Date()
    @Published var historyLogging: HistoryLoggingMode = .inherit
    @Published private(set) var appearance = TabAppearance()
    @Published var label: String
    let executable: String
    private(set) var arguments: [String]
    private(set) var server: Server?
    private(set) var connectionContext: SSHLaunchContext?
    @Published private(set) var sftp: SFTPModel?
    @Published var showSFTP = false
    @Published var statusBarVisible = false
    @Published var sizeLocked = false
    @Published var encoding: TerminalEncoding = .utf8 {
        didSet {
            do { try terminal.setEncoding(encoding) }
            catch { status = error.localizedDescription }
        }
    }
    var directory: String
    let terminal = MouseTerminalView(frame: NSRect(x: 0, y: 0, width: 900, height: 560))
    @Published var status = "准备启动"
    @Published var isRunning = false
    @Published private(set) var canReconnect = false
    var onProcessExit: ((Int32?) -> Void)?
    var onNormalExit: (() -> Void)?
    private var configuredServer: Server?
    var sourceServer: Server? { configuredServer ?? server }
    private let retainOnExit: Bool
    private let launchEnvironment: [String: String]?
    private var launchProxy: CodexSOCKSProxy?
    private var started = false
    private var stopped = false
    private var themeSubscription: AnyCancellable?
    private var authentication: SSHAuthentication?
    private var loginDiagnostics: SSHLoginDiagnostics?
    private var retryWithoutKeys = false
    private let sshConfig: String?
    private let passwordStore: PasswordStore

    init(label: String, executable: String, arguments: [String], server: Server? = nil, context: SSHLaunchContext? = nil, directory: String? = nil, launchEnvironment: [String: String]? = nil, launchProxy: CodexSOCKSProxy? = nil, retainOnExit: Bool = false,
         sshConfig: String? = nil, passwordStore: PasswordStore = SQLitePasswordStore()) {
        self.sshConfig = sshConfig
        self.passwordStore = passwordStore
        self.retainOnExit = retainOnExit
        self.launchProxy = launchProxy
        self.launchEnvironment = launchEnvironment
        self.label = label
        self.executable = executable
        self.arguments = arguments
        self.server = server
        self.appearance = server?.tabAppearance ?? TabAppearance()
        self.historyLogging = server?.historyLogging ?? .inherit
        self.configuredServer = server
        self.connectionContext = context
        self.directory = directory ?? FileManager.default.homeDirectoryForCurrentUser.path
        if let server, let context { sftp = SFTPModel(server: server, context: context) } else { sftp = nil }
        super.init()
        terminal.processDelegate = self
        terminal.configureOutputHighlighting(isSSH: executable == "/usr/bin/ssh")
        HistoryMemoryBudget.shared.register(terminal, id: id)
        if let server {
            terminal.zmodem = ZmodemBridge(terminal: terminal, identity: server.id.uuidString)
            terminal.registerForDraggedTypes([.fileURL])
            terminal.canUploadFiles = { [weak self] in
                guard let self, self.isRunning, let path = self.connectionContext?.controlPath else { return false }
                return FileManager.default.fileExists(atPath: path)
            }
        }
        ThemePreferences.shared.apply(to: terminal)
        themeSubscription = ThemePreferences.shared.$theme.dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in
            guard let self else { return }; ThemePreferences.shared.apply(to: self.terminal)
        }
    }

    func setAppearance(_ value: TabAppearance) {
        appearance = value
        configuredServer?.tabAppearance = value == TabAppearance() ? nil : value
        server?.tabAppearance = value == TabAppearance() ? nil : value
    }

    func start() {
        guard !started, !stopped else { return }
        started = true
        if executable == "/usr/bin/ssh", connectionContext == nil, let server {
            status = "准备 SSH 连接…"
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                do {
                    let resolved = try SSHConfigurationResolver.resolvingJump(server)
                    let context = try SSHLaunchContext(server: resolved)
                    let args = try resolved.sshArguments(controlPath: context.controlPath, configPath: context.configPath ?? self?.sshConfig, includeForwards: false)
                    DispatchQueue.main.async {
                        guard let self, !self.stopped else { return }
                        self.server = resolved; self.connectionContext = context; self.arguments = args
                        self.sftp = SFTPModel(server: resolved, context: context)
                        self.launch()
                    }
                } catch {
                    DispatchQueue.main.async {
                        guard let self, !self.stopped else { return }
                        self.connectionFailed(error.localizedDescription)
                    }
                }
            }
        } else { launch() }
    }

    func historySnapshot() -> SessionHistory {
        let emulator = terminal.getTerminal()
        var text = String(decoding: emulator.getBufferAsData(kind: .normal), as: UTF8.self)
        if emulator.isCurrentBufferAlternate {
            text += "\n[全屏程序当前画面]\n" + String(decoding: emulator.getBufferAsData(kind: .alt), as: UTF8.self)
        }
        // SwiftTerm exports the continuation cell of wide characters as NUL.
        // It is a grid placeholder, not part of the user's text.
        return SessionHistory(id: id, label: label, started: startedAt, text: text.replacingOccurrences(of: "\0", with: ""))
    }

    private func launch() {
        inputGeneration = UUID()
        var environment = launchEnvironment ?? ProcessInfo.processInfo.environment
        if let mode = server?.x11Forwarding, mode != .disabled {
            if environment["DISPLAY", default: ""].isEmpty {
                let process = Process(), output = Pipe()
                process.executableURL = URL(fileURLWithPath: "/bin/launchctl"); process.arguments = ["getenv", "DISPLAY"]
                process.standardOutput = output; process.standardError = FileHandle.nullDevice
                if (try? process.run()) != nil {
                    let display = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
                    process.waitUntilExit()
                    if !display.isEmpty { environment["DISPLAY"] = display }
                }
            }
            guard !environment["DISPLAY", default: ""].isEmpty else {
                connectionFailed("未检测到 X11 DISPLAY，请安装并启动 XQuartz 后重新连接，或关闭 X11 转发。"); return
            }
        }
        if executable == "/usr/bin/ssh", let server, let context = connectionContext {
            do {
                authentication = try SSHAuthentication(server: server, credentialServer: configuredServer, store: passwordStore, context: context, terminal: terminal) { [weak self] message in self?.status = message }
                environment.merge(authentication!.environment) { _, value in value }
            } catch { connectionFailed(error.localizedDescription); return }
        }
        environment["TERM"] = "xterm-256color"
        environment["COLORTERM"] = "truecolor"
        environment["TERM_PROGRAM"] = "MyTerm"
        environment["SHELL"] = "/bin/bash"
        environment["BASH_SILENCE_DEPRECATION_WARNING"] = "1"
        // A new PTY owns its size and is not a client of the launching shell's tmux.
        for key in ["LINES", "COLUMNS", "TMUX", "TMUX_PANE", "STY"] { environment.removeValue(forKey: key) }
        if environment["LANG"] == nil { environment["LANG"] = "en_US.UTF-8" }
        var launchExecutable = executable, launchArguments = arguments
        if executable == "/usr/bin/ssh", let server, (server.authentication ?? .automatic) == .automatic,
           let context = connectionContext {
            if retryWithoutKeys {
                // OpenSSH uses the first value. Keep host policies and the original route.
                launchArguments = ["-o", "PubkeyAuthentication=no", "-o", "PreferredAuthentications=password,keyboard-interactive"] + launchArguments
            } else {
                loginDiagnostics = SSHLoginDiagnostics(directory: context.directory) { [weak self] text in
                    self?.terminal.feed(text: text)
                }
                if let loginDiagnostics { launchArguments = ["-E", loginDiagnostics.path] + launchArguments }
            }
        }
        terminal.trzszEnabled = false
        terminal.dragUploadProtocol = server?.dragUploadProtocol ?? .automatic
        if executable == "/usr/bin/ssh", server?.trzszEnabled ?? true {
            let helper = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/trzsz").path
            guard FileManager.default.isExecutableFile(atPath: helper) else {
                connectionFailed("trzsz 客户端缺失，请重新安装 MyTerm 或关闭该连接的 trzsz 支持。"); return
            }
            launchExecutable = helper; launchArguments = TrzszIntegration.arguments(sshArguments: launchArguments)
            terminal.trzszEnabled = true
        }
        terminal.startProcess(executable: launchExecutable, args: launchArguments,
            environment: environment.map { "\($0.key)=\($0.value)" },
            currentDirectory: directory)
        isRunning = terminal.process.running
        if isRunning, executable == "/usr/bin/ssh", let server, let context = connectionContext {
            forwarding.start(rules: server.forwards ?? [], context: context)
        }
        status = isRunning ? (executable == "/usr/bin/ssh" ? "SSH 进程运行中" : "Bash") : "启动失败"
        if !isRunning, executable == "/usr/bin/ssh" { connectionFailed("SSH 启动失败") }
    }

    private func connectionFailed(_ message: String) {
        guard !stopped else { return }
        forwarding.stop()
        canReconnect = true
        status = "\(message) · 按 R 重新连接"
        terminal.reconnectHandler = { [weak self] in self?.reconnect() }
        terminal.showConnectionFailure(L10n.text(message))
    }

    // Only the next connection uses edited shared profiles; the active transport is untouched.
    func updateSharedJumps(from servers: [Server], profiles: [SSHJumpServer] = []) {
        if let source = sourceServer { configuredServer = SharedSSHJumps.resolving(source, from: servers, profiles: profiles) }
    }

    func reconnect() {
        guard canReconnect, !stopped, !terminal.process.running else { return }
        retryWithoutKeys = false
        canReconnect = false; terminal.reconnectHandler = nil
        terminal.selection.selectNone()
        if !terminal.isHiddenOrHasHiddenAncestor, !terminal.visibleRect.isEmpty {
            terminal.window?.makeFirstResponder(terminal)
        }
        authentication?.stop(); authentication = nil; sftp?.stop(); sftp = nil
        terminal.zmodem?.cancel()
        connectionContext = nil; server = configuredServer
        try? terminal.setEncoding(encoding)
        // Preserve normal scrollback while leaving a disconnected full-screen program.
        if terminal.getTerminal().isCurrentBufferAlternate {
            terminal.feed(text: "\u{1b}[?1049l")
        }
        terminal.feed(text: "\u{1b}[0m\u{1b}[?1000l\u{1b}[?1002l\u{1b}[?1003l\u{1b}[?1006l\u{1b}[?2004l\r\n[正在重新连接 SSH…]\r\n")
        started = false; start()
    }

    func stop() {
        if retainOnExit { let completion = onProcessExit; onProcessExit = nil; completion?(nil) }
        forwarding.stop()
        launchProxy = nil
        stopped = true
        loginDiagnostics = nil
        canReconnect = false; terminal.reconnectHandler = nil
        authentication?.stop(); authentication = nil
        sftp?.stop()
        terminal.zmodem?.cancel()
        guard started else { return }
        if terminal.process.shellPid > 0 {
            let pid = terminal.process.shellPid
            // Interactive Bash ignores SIGTERM. Hang up its terminal session first.
            let foreground = tcgetpgrp(terminal.process.childfd)
            if foreground > 0, getsid(foreground) == pid { kill(-foreground, SIGHUP) }
            if pid > 0 { kill(pid, SIGHUP) }
            terminal.terminate()
            ChildProcessCleanup.reap(pid)
        }
        isRunning = false
    }

    deinit { HistoryMemoryBudget.shared.remove(id) }

    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {
        HistoryMemoryBudget.shared.resized(id, columns: newCols)
    }
    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
        guard server == nil, let directory, let url = URL(string: directory), url.isFileURL,
              FileManager.default.fileExists(atPath: url.path) else { return }
        self.directory = url.path
    }
    func processTerminated(source: TerminalView, exitCode: Int32?) {
        if retainOnExit {
            RunLoop.main.perform { [weak self] in self?.handleProcessTermination(exitCode: exitCode) }
        } else {
            DispatchQueue.main.async { [weak self] in self?.handleProcessTermination(exitCode: exitCode) }
        }
    }

    // Process callbacks arrive off the UI queue; keep state changes and the
    // disconnect presentation together on the main thread.
    func handleProcessTermination(exitCode: Int32?) {
        guard !stopped else { return }
        isRunning = false
        forwarding.stop()
        let exhausted = loginDiagnostics?.exhaustedKeyAttempts() == true
        loginDiagnostics = nil
        let retry = exhausted && !retryWithoutKeys && exitCode == (255 << 8)
            && authentication?.receivedChallenge == false && authentication?.established == false
            && connectionContext.map { !FileManager.default.fileExists(atPath: $0.controlPath) } == true
        authentication?.stop(); authentication = nil
        sftp?.stop(); sftp = nil
        if retainOnExit {
            let detail: String
            if let code = exitCode {
                detail = code & 0x7f == 0 ? "exit=\((code >> 8) & 0xff)" : "signal=\(code & 0x7f)"
            } else { detail = "exit=unknown" }
            status = L10n.text("Codex 已结束，输出已保留") + " (" + detail + ")"
            if exitCode != 0 {
                let emulator = terminal.getTerminal()
                let recent = emulator.getHostSnapshot(screen: false, maximumRows: 200).text
                    + (emulator.isCurrentBufferAlternate ? emulator.getHostSnapshot(screen: true, maximumRows: 200).text : "")
                if let diagnosis = CodexFailureDiagnosis.message(for: recent) {
                    status += " · " + L10n.text(diagnosis)
                }
            }
            statusBarVisible = true
            terminal.showConnectionFailure(status, reconnectHint: false)
            let completion = onProcessExit; onProcessExit = nil
            completion?(exitCode)
            return
        }
        guard executable == "/usr/bin/ssh" else {
            status = "会话已结束"
            if let status = exitCode, status & 0x7f == 0 { onNormalExit?() }
            return
        }
        terminal.zmodem?.cancel()
        if retry {
            retryWithoutKeys = true
            started = false
            connectionContext = nil
            start()
            return
        }
        // SwiftTerm 1.20's forkpty backend passes raw waitpid status, not an exit code.
        if let status = exitCode, status & 0x7f == 0, (status >> 8) & 0xff != 255 {
            self.status = "SSH 已退出"; onNormalExit?()
        } else {
            connectionFailed("SSH 连接已断开")
        }
    }

}

struct TerminalSurface: NSViewRepresentable {
    @ObservedObject private var theme = ThemePreferences.shared
    @ObservedObject var session: TerminalSession
    var isFocused = true

    func makeNSView(context: Context) -> TerminalContainer {
        TerminalContainer(session: session, isFocused: isFocused)
    }

    func updateNSView(_ container: TerminalContainer, context: Context) {
        container.configure(session, isFocused: isFocused)
    }
}

/// Keeps SwiftUI's transient zero-sized layouts away from the PTY. Dimensions use
/// AppKit points, so backing-scale changes do not multiply the terminal grid.
final class TerminalContainer: NSView {
    private let scroll = NSScrollView()
    private var session: TerminalSession
    private var pending: DispatchWorkItem?
    private var focusOnAttach = true
    private var isFocused = true
    init(session: TerminalSession, isFocused: Bool = true) {
        self.session = session
        super.init(frame: .zero)
        scroll.drawsBackground = false; scroll.borderType = .noBorder
        scroll.autohidesScrollers = true
        addSubview(scroll)
        configure(session, isFocused: isFocused)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    func configure(_ session: TerminalSession, isFocused: Bool = true) {
        if isFocused && !self.isFocused { focusOnAttach = true }
        self.isFocused = isFocused
        session.terminal.paneIsActive = isFocused
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        needsDisplay = true
        self.session = session
        if window != nil && scroll.documentView !== session.terminal {
            focusOnAttach = true
            session.terminal.removeFromSuperview()
            session.terminal.autoresizingMask = []
            scroll.documentView = session.terminal
        }
        scroll.hasHorizontalScroller = session.sizeLocked
        scroll.hasVerticalScroller = session.sizeLocked
        needsLayout = true
        scheduleSize()
    }
    override func draw(_ dirtyRect: NSRect) {
        let theme = ThemePreferences.shared.theme
        theme.background.native.withAlphaComponent(theme.backgroundOpacity).setFill()
        let path = NSBezierPath(rect: bounds)
        if session.terminal.window != nil {
            // The document can retain its old width during the PTY resize debounce.
            // Subtract only pixels actually visible through the clip view; otherwise
            // a shrinking viewport punches a transparent hole in the right gutter.
            let viewport = scroll.contentView.convert(scroll.contentView.bounds, to: self)
            let terminalRect = session.terminal.convert(session.terminal.bounds, to: self)
                .intersection(viewport).intersection(bounds)
            if !terminalRect.isEmpty { path.appendRect(terminalRect) }
        }
        path.windingRule = .evenOdd
        path.fill()
    }
    override func layout() {
        super.layout()
        needsDisplay = true
        scroll.frame = NSRect(x: bounds.minX + 8, y: bounds.minY,
                              width: max(0, bounds.width - 16), height: bounds.height)
        scheduleSize()
    }
    private func scheduleSize() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.applySize() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
    }
    private func applySize() {
        guard window != nil, scroll.documentView === session.terminal,
              bounds.width >= 160, bounds.height >= 80 else { return }
        if !session.sizeLocked {
            let size = scroll.contentSize
            if session.terminal.frame.size != size { session.terminal.setFrameSize(size) }
            scroll.contentView.scroll(to: .zero)
            needsDisplay = true
        }
        session.start()
        if focusOnAttach && isFocused { window?.makeFirstResponder(session.terminal); focusOnAttach = false }
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window {
            // SwiftUI can remount the same container/document pair. AppKit then
            // leaves the window as responder, without a document swap to rearm
            // focus. Keep an existing editor/other pane's responder intact.
            if window.firstResponder == nil || window.firstResponder === window { focusOnAttach = true }
            configure(session, isFocused: isFocused); needsLayout = true
        }
    }
}
