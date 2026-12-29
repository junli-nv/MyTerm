import Foundation
import Darwin

public struct CodexExecutionLimits: Codable, Equatable {
    public var minutes: Int
    public var commands: Int
    public static let maximumCommandBytes = 32768
    public static let maximumOutputBytes = 8 * 1048576
    public var commandBytes: Int
    public var timeoutSeconds: Int
    public var softTimeoutSeconds: Int
    public var transferTimeoutSeconds: Int
    public var outputMiB: Int
    public var alwaysAllow: Bool
    public var outputBytes: Int { outputMiB * 1048576 }
    public init(minutes: Int = 300, commands: Int = 1000, commandBytes: Int = 16384,
                timeoutSeconds: Int = 1800, outputMiB: Int = 4, alwaysAllow: Bool = false,
                softTimeoutSeconds: Int? = nil, transferTimeoutSeconds: Int = 600) {
        self.softTimeoutSeconds = softTimeoutSeconds ?? (timeoutSeconds > 300 ? 300 : Self.reminder(timeoutSeconds))
        self.transferTimeoutSeconds = transferTimeoutSeconds
        self.minutes = minutes; self.commands = commands; self.commandBytes = commandBytes
        self.timeoutSeconds = timeoutSeconds; self.outputMiB = outputMiB; self.alwaysAllow = alwaysAllow
    }
    // One-second legacy caps leave no time for a reminder.
    private static func reminder(_ cap: Int) -> Int { cap > 60 ? 60 : max(1, cap / 2) }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let hard = try values.decode(Int.self, forKey: .timeoutSeconds)
        try self.init(minutes: values.decode(Int.self, forKey: .minutes),
                      commands: values.decode(Int.self, forKey: .commands),
                      commandBytes: values.decode(Int.self, forKey: .commandBytes),
                      timeoutSeconds: hard, outputMiB: values.decode(Int.self, forKey: .outputMiB),
                      alwaysAllow: values.decode(Bool.self, forKey: .alwaysAllow),
                      softTimeoutSeconds: values.decodeIfPresent(Int.self, forKey: .softTimeoutSeconds) ?? Self.reminder(hard),
                      transferTimeoutSeconds: values.decodeIfPresent(Int.self, forKey: .transferTimeoutSeconds) ?? hard)
    }

    public func validate() throws {
        guard (1...3600).contains(transferTimeoutSeconds), softTimeoutSeconds > 0,
              softTimeoutSeconds < timeoutSeconds || (timeoutSeconds == 1 && softTimeoutSeconds == 1) else {
            throw ConfigurationError.invalid("Invalid reminder or file transfer timeout")
        }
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
    private var started = ProcessInfo.processInfo.systemUptime
    private var ended: TimeInterval?
    private var reminder: TimeInterval?
    private var hardLimit: TimeInterval
    private var grantLimited = false
    private var timedOut = false
    private var cancellation: String?
    private var elapsed: TimeInterval { (ended ?? ProcessInfo.processInfo.systemUptime) - started }
    private var reminderDue: Bool {
        state == "running" && !cancelled && (reminder.map { $0 < hardLimit && elapsed >= $0 } ?? false)
    }
    private let maximumOutputBytes: Int
    public init(executable: String = "/usr/bin/ssh", arguments: [String], timeout: TimeInterval = 60, maximumOutputBytes: Int = 1048576, softTimeout: TimeInterval? = nil, authorization: Date? = nil) throws {
        guard timeout.isFinite, timeout > 0, timeout <= 3600,
              (1...CodexExecutionLimits.maximumOutputBytes).contains(maximumOutputBytes) else {
            throw ConfigurationError.invalid("Invalid command process limits")
        }
        reminder = softTimeout
        let remaining = max(0.001, authorization?.timeIntervalSinceNow ?? timeout)
        grantLimited = remaining < timeout
        hardLimit = min(remaining, timeout)
        self.maximumOutputBytes = maximumOutputBytes
        process.executableURL = URL(fileURLWithPath: executable); process.arguments = arguments
        process.environment = ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": NSHomeDirectory(), "LANG": "en_US.UTF-8"]
        let pipe = Pipe()
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe; process.standardError = pipe
        try process.run()
        started = ProcessInfo.processInfo.systemUptime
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
            lock.lock(); ended = ProcessInfo.processInfo.systemUptime; exitCode = process.terminationStatus
            if let drainError {
                if !cancelled { truncated = true }
                if incompleteReason.isEmpty { incompleteReason = drainError }
            }
            state = cancelled ? "cancelled" : "completed"; lock.unlock()
        }
        scheduleTimeout(after: hardLimit)
    }

    // Limits are measured from the original launch. The existing timer checks
    // the current deadline under the cancellation lock before taking action.
    public func extendLimits(timeout: TimeInterval, softTimeout: TimeInterval, authorizationRemaining: TimeInterval) {
        lock.lock(); defer { lock.unlock() }
        guard state == "running", !cancelled, elapsed < hardLimit, timeout <= 3600 else { return }
        let grantEnd = elapsed + authorizationRemaining
        grantLimited = grantEnd < timeout
        let previous = hardLimit
        hardLimit = min(timeout, grantEnd)
        if hardLimit < previous { scheduleTimeout(after: max(0, hardLimit - elapsed)) }
        reminder = softTimeout
    }
    private func scheduleTimeout(after delay: TimeInterval) {
        DispatchQueue.global().asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.stop(reason: "command_timeout", timer: true)
        }
    }
    public func cancel(force: Bool = false, reason: String = "codex_cancelled") {
        stop(reason: reason, force: force)
    }
    private func stop(reason: String, force: Bool = false, timer: Bool = false) {
        lock.lock()
        guard state == "running", !cancelled || force else { lock.unlock(); return }
        if timer {
            let remaining = hardLimit - elapsed
            if remaining > 0 { lock.unlock(); scheduleTimeout(after: remaining); return }
            if !process.isRunning { lock.unlock(); return }
        }
        if !cancelled {
            timedOut = timer && !grantLimited
            cancellation = timer && grantLimited ? "authorization_expired" : reason
        }
        cancelled = true
        if incompleteReason.isEmpty { incompleteReason = timedOut ? "timeout" : "cancelled" }
        lock.unlock()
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
        public let softTimeoutReached: Bool
        public let timedOut: Bool
        public let byteCount: Int
        public let truncated: Bool
        public let cancelled: Bool
        public let exitCode: Int32?
    }
    /// Cheap status polling without decoding or copying retained command output.
    public var progress: Progress {
        lock.lock(); defer { lock.unlock() }
        return Progress(state: state, softTimeoutReached: reminderDue, timedOut: timedOut, byteCount: bytes.count, truncated: truncated, cancelled: cancelled, exitCode: exitCode)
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
        result["elapsed_seconds"] = Int(elapsed)
        result["soft_timeout_reached"] = reminderDue
        result["effective_timeout_seconds"] = hardLimit
        result["timed_out"] = timedOut
        if let cancellation { result["cancel_reason"] = cancellation }
        if cancelled { result["remote_process_state"] = "unknown" }
        return result
    }
}
