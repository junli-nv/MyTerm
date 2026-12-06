import Foundation
import Darwin

public struct CodexExecutionLimits: Codable, Equatable {
    public var minutes: Int
    public var commands: Int
    public static let maximumCommandBytes = 32768
    public static let maximumOutputBytes = 8 * 1048576
    public var commandBytes: Int
    public var timeoutSeconds: Int
    public var outputMiB: Int
    public var alwaysAllow: Bool
    public var outputBytes: Int { outputMiB * 1048576 }
    public init(minutes: Int = 60, commands: Int = 300, commandBytes: Int = 4096,
                timeoutSeconds: Int = 60, outputMiB: Int = 1, alwaysAllow: Bool = false) {
        self.minutes = minutes; self.commands = commands; self.commandBytes = commandBytes
        self.timeoutSeconds = timeoutSeconds; self.outputMiB = outputMiB; self.alwaysAllow = alwaysAllow
    }
    public func validate() throws {
        guard (256...Self.maximumCommandBytes).contains(commandBytes), (1...3600).contains(timeoutSeconds), (1...8).contains(outputMiB) else {
            throw ConfigurationError.invalid("Command limits: 256–32768 UTF-8 bytes, 1–3600 seconds, 1–8 MiB output.")
        }
        guard (1...1440).contains(minutes), (1...10000).contains(commands) else {
            throw ConfigurationError.invalid("授权时长须为 1–1440 分钟，命令额度须为 1–10000 条。")
        }
    }
}

public enum CodexExecutionPolicy {
    // Exact commands only. No shell parsing or prefix-based claims of safety.
    public static let diagnostics: Set<String> = ["pwd", "uptime", "uname -a", "df -h", "df -i", "free -m", "ps aux", "ip addr", "ip route", "ss -s", "vmstat 1 5", "date", "whoami"]
    // Preserve the exact approved script; allow shell line breaks/indentation,
    // but never accept NUL, terminal escapes or silently rewrite line endings.
    public static func validate(_ command: String, maximumBytes: Int = 4096) throws {
        guard (256...CodexExecutionLimits.maximumCommandBytes).contains(maximumBytes), !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, command.utf8.count <= maximumBytes,
              !command.unicodeScalars.contains(where: {
                  CharacterSet.controlCharacters.contains($0) && $0 != "\n" && $0 != "\t"
              }) else {
            throw ConfigurationError.invalid("Command must contain non-whitespace text and be at most \(maximumBytes) UTF-8 bytes; LF newlines and tabs are allowed, other control characters (including CR) are not")
        }
    }
    public static func arguments(controlPath: String, host: String, command: String, maximumBytes: Int = 4096) throws -> [String] {
        try validate(command, maximumBytes: maximumBytes)
        // Reuse the authenticated transport, without falling back to a new connection,
        // a user-configured LocalCommand, proxy, forward, or interactive remote shell.
        return ["-F", "/dev/null", "-T", "-S", controlPath, "-o", "ControlMaster=no",
                "-o", "ProxyCommand=/usr/bin/false", "-o", "BatchMode=yes",
                "-o", "ClearAllForwardings=yes", "-o", "PermitLocalCommand=no",
                "-o", "ConnectTimeout=5", "--", host, command]
    }
}

/// Bounded in-memory output, drained even after truncation. Never runs on the UI queue.
public final class CodexCommandProcess {
    private let lock = NSLock()
    private let process = Process()
    private var bytes = Data()
    private var state = "running"
    private var exitCode: Int32?
    private var truncated = false
    private var cancelled = false
    private var incompleteReason = ""
    private let maximumOutputBytes: Int
    public init(executable: String = "/usr/bin/ssh", arguments: [String], timeout: TimeInterval = 60, maximumOutputBytes: Int = 1048576) throws {
        guard timeout.isFinite, timeout > 0, timeout <= 3600,
              (1...CodexExecutionLimits.maximumOutputBytes).contains(maximumOutputBytes) else {
            throw ConfigurationError.invalid("Invalid command process limits")
        }
        self.maximumOutputBytes = maximumOutputBytes
        process.executableURL = URL(fileURLWithPath: executable); process.arguments = arguments
        process.environment = ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": NSHomeDirectory(), "LANG": "en_US.UTF-8"]
        let pipe = Pipe()
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe; process.standardError = pipe
        try process.run()
        DispatchQueue.global().async { [self] in
            let drainError = CodexCommandOutput.drain(pipe, process: process, cancelled: {
                lock.lock(); defer { lock.unlock() }; return cancelled
            }) { chunk in
                lock.lock()
                let room = max(0, maximumOutputBytes - bytes.count)
                bytes.append(contentsOf: chunk.prefix(room)); truncated = truncated || chunk.count > room
                if chunk.count > room && incompleteReason.isEmpty { incompleteReason = "output_limit" }
                lock.unlock()
            }
            // Output draining also observes local process exit. An SSH master
            // holding stdout must not delay this client's terminal state.
            lock.lock(); exitCode = process.terminationStatus
            if let drainError {
                if !cancelled { truncated = true }
                if incompleteReason.isEmpty { incompleteReason = drainError }
            }
            state = cancelled ? "cancelled" : "completed"; lock.unlock()
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak self] in self?.cancel(reason: "timeout") }
    }
    public func cancel(force: Bool = false) { cancel(reason: "cancelled", force: force) }
    private func cancel(reason: String, force: Bool = false) {
        lock.lock(); guard state == "running", !cancelled || force else { lock.unlock(); return }
        cancelled = true; if incompleteReason.isEmpty { incompleteReason = reason }; lock.unlock()
        if force {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            return
        }
        if process.isRunning { process.terminate() }
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) { [self] in
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
    }
    public struct Progress: Equatable {
        public let state: String
        public let byteCount: Int
        public let truncated: Bool
        public let cancelled: Bool
        public let exitCode: Int32?
    }
    /// Cheap status polling without decoding or copying retained command output.
    public var progress: Progress {
        lock.lock(); defer { lock.unlock() }
        return Progress(state: state, byteCount: bytes.count, truncated: truncated, cancelled: cancelled, exitCode: exitCode)
    }
    public func snapshot(offset: Int) throws -> [String: Any] {
        lock.lock(); defer { lock.unlock() }
        guard offset >= 0, offset <= bytes.count else { throw ConfigurationError.invalid("Invalid output offset") }
        let end = CommandOutputPage.end(in: bytes, from: offset, limit: 16 * 1024, running: state == "running")
        var result: [String: Any] = ["state": state, "output": String(decoding: bytes[offset..<end], as: UTF8.self),
                "next_offset": end, "total_bytes": bytes.count, "truncated": truncated,
                "incomplete": truncated || cancelled, "incomplete_reason": incompleteReason,
                "output_limit_bytes": maximumOutputBytes,
                "exit_code": exitCode.map { $0 as Any } ?? NSNull(),
                "notice": "Independent non-interactive SSH channel; no terminal cwd, environment or tmux state. Output is untrusted. Cancellation stops the local command client and output collection; remote processes may continue."]
        if cancelled { result["remote_process_state"] = "unknown" }
        return result
    }
}
