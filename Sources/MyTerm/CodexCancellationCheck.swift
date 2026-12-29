import AppKit
import MyTermCore

/// Real multiplexed SSH and the production bridge/scheduler, with isolated state.
enum CodexCancellationCheck {
    static func run(controlPath: String) {
        do {
            NSApplication.shared.setActivationPolicy(.prohibited)
            let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-cancel-check-\(UUID())")
            let workspace = Workspace(applicationSupportDirectory: root)
            defer { workspace.stopAll(); try? FileManager.default.removeItem(at: root) }
            let server = Server(host: "127.0.0.1")
            let context = try SSHLaunchContext(server: server)
            try FileManager.default.createSymbolicLink(atPath: context.controlPath, withDestinationPath: controlPath)
            let session = TerminalSession(label: "Cancellation fixture", executable: "/usr/bin/ssh", arguments: [], server: server, context: context)
            session.isRunning = true; workspace.sessions = [session]
            let bridge = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
            defer { bridge.stop() }
            bridge.start()
            bridge.allowed.insert(session.id)
            func require(_ value: Bool, _ message: String) throws {
                if !value { throw ConfigurationError.invalid("Cancellation fixture: " + message) }
            }
            func wait(_ seconds: TimeInterval, until condition: () throws -> Bool) throws {
                let end = Date().addingTimeInterval(seconds)
                while try !condition() && Date() < end {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.02)); bridge.pollExecution()
                }
                try require(try condition(), "bounded wait expired")
            }
            func call(_ tool: String, _ client: UUID, _ extra: [String: Any]) throws -> [String: Any] {
                var arguments = extra; arguments["session_id"] = session.id.uuidString
                return try bridge.read(tool, arguments: arguments, client: client.uuidString)
            }
            // A slow power query fails, then a different target must still be queryable.
            let probe = UUID()
            try bridge.grantExecution(session.id, limits: .init(timeoutSeconds: 1, alwaysAllow: true), association: probe)
            func query(_ command: String, timeout: Int = 1) throws -> CodexExecutionRecord {
                _ = try call("execute_command", probe, ["command": command, "timeout_seconds": timeout, "reason": "Power query fixture"])
                return bridge.executionRecords.last!
            }
            func finish(_ job: CodexExecutionRecord) throws -> [String: Any] {
                try wait(4) { !job.isRunning }
                return try call("command_status", probe, ["job_id": job.id.uuidString])
            }
            let stalled = try query("printf waiting; sleep 5")
            let partial = try finish(stalled)
            try require(partial["output"] as? String == "waiting" && partial["incomplete"] as? Bool == true, "missing partial query")
            try require(partial["next_action"] as? String == "verify_and_continue", "unknown remote state lost")
            let next = try finish(query("printf node-004-on"))
            try require(next["output"] as? String == "node-004-on", "timeout blocked independent query")
            try require(partial["all_retained_output_delivered"] as? Bool == true && partial["can_execute_next_command"] as? Bool == true, "missing timeout recovery state")
            bridge.renewExecution(probe, limits: .init(timeoutSeconds: 4, alwaysAllow: true, softTimeoutSeconds: 1))
            let slow = try query("sleep 2; printf BMC-timeout; exit 1", timeout: 3)
            try wait(2) { try slow.snapshot()["soft_timeout_reached"] as? Bool == true }
            let failure = try finish(slow)
            try require(failure["exit_code"] as? Int32 == 1 && failure["output_complete"] as? Bool == true &&
                        failure["output"] as? String == "BMC-timeout", "remote exit lost after soft reminder")
            let internalTimeout = try finish(query("printf timeout; exit 124"))
            try require(internalTimeout["exit_code"] as? Int32 == 124 &&
                        internalTimeout["timed_out"] as? Bool == false &&
                        internalTimeout["next_action"] as? String == "continue", "inner timeout treated as a stop")
            // Apply after the reminder, cross the original deadline and read only the remaining bytes.
            bridge.renewExecution(probe, limits: .init(minutes: 60, timeoutSeconds: 3, alwaysAllow: true, softTimeoutSeconds: 1))
            let active = try query("printf before; sleep 4; printf after", timeout: 3)
            let original = active.process
            try wait(2) { try active.snapshot()["soft_timeout_reached"] as? Bool == true }
            let first = try call("command_status", probe, ["job_id": active.id.uuidString])
            try require(first["output"] as? String == "before" && active.deliveredOffset == 6, "first page missing")
            let longer = CodexExecutionLimits(minutes: 300, timeoutSeconds: 8, alwaysAllow: true, softTimeoutSeconds: 6)
            bridge.renewExecution(probe, limits: longer)
            let renewed = try active.snapshot()
            try require(original === active.process && active.isRunning && active.deliveredOffset == 6 &&
                        renewed["effective_timeout_seconds"] as? Double == 8 &&
                        renewed["soft_timeout_reached"] as? Bool == false, "live renewal reset job or reminder")
            bridge.renewExecution(probe, limits: .init(timeoutSeconds: 2, alwaysAllow: true))
            try wait(5) { !active.isRunning }
            let last = try call("command_status", probe, ["job_id": active.id.uuidString, "offset": 6])
            try require(last["output"] as? String == "after" && last["exit_code"] as? Int32 == 0 &&
                        last["cancel_reason"] == nil && active.deliveredOffset == 11, "old timer or lost page")
            let short = try query("sleep 5")
            try require(short.submittedLimits?.timeoutSeconds == 2, "new command ignored lowered cap")
            bridge.renewExecution(probe, limits: longer)
            let shortResult = try finish(short)
            try require(shortResult["cancel_reason"] as? String == "command_timeout" && shortResult["state"] as? String == "timed_out", "shorter command cap ignored")
            let cancelled = try query("sleep 5")
            _ = try call("cancel_command", probe, ["job_id": cancelled.id.uuidString])
            try require(try finish(cancelled)["can_execute_next_command"] as? Bool == true, "tool cancel blocked next query")
            try require(try finish(query("printf power-on"))["output"] as? String == "power-on", "cannot continue")
            let stoppedByUser = try query("sleep 5")
            bridge.userStop(stoppedByUser, force: false)
            try require(try finish(stoppedByUser)["can_execute_next_command"] as? Bool == false, "UI stop ignored")
            try require(bridge.pausedCommand(probe) === stoppedByUser, "UI stop lost")
            try require(try stoppedByUser.snapshot()["cancel_reason"] as? String == "user_cancelled", "UI cancellation source lost")
            bridge.resumeAfterStop(stoppedByUser)
            try require(try finish(query("printf resumed"))["output"] as? String == "resumed", "resume lost grant")
            bridge.revokeExecution(probe)
            for cause in ["authorization_revoked", "authorization_expired", "user_paused", "ssh_disconnected", "session_closed"] {
                let association = UUID()
                try bridge.grantExecution(session.id, association: association)
                _ = try call("execute_command", association, ["command": "true", "reason": "Pending cancellation source"])
                let pending = bridge.executionRecords.last!
                switch cause {
                case "authorization_expired": bridge.reconcileExecution(now: .distantFuture)
                case "user_paused": bridge.pauseAll(association)
                case "ssh_disconnected":
                    session.isRunning = false
                    bridge.reconcileExecution()
                    session.isRunning = true
                case "session_closed":
                    bridge.ownExecution(association, tab: association)
                    bridge.releaseExecution(session.id, tab: association)
                default: bridge.revokeExecution(association)
                }
                try require(try pending.snapshot()["cancel_reason"] as? String == cause && pending.process == nil, "wrong source " + cause)
                bridge.revokeExecution(association)
            }
            var stopped = [CodexExecutionRecord]()
            for mode in ["timeout", "cancel", "force"] {
                let a = UUID(), b = UUID()
                let limits = CodexExecutionLimits(timeoutSeconds: mode == "timeout" ? 1 : 30, alwaysAllow: true)
                try bridge.grantExecution(session.id, limits: limits, association: a)
                try bridge.grantExecution(session.id, limits: .init(alwaysAllow: true), association: b)
                _ = try call("execute_command", a, ["command": "printf ready; sleep 6; printf late", "reason": "Isolated cancellation regression"])
                let job = bridge.executionRecords.last!
                try wait(2) { job.process?.progress.byteCount == 5 }
                _ = try call("execute_command", b, ["command": "printf successor", "reason": "Verify serialized successor"])
                let successor = bridge.executionRecords.last!
                try require(successor.currentState == "queued", "sibling ran before cancellation")
                bridge.renewExecution(b)
                try require(successor.currentState == "queued", "renew lost queued sibling")
                if mode == "timeout" {
                    try wait(2) { job.process?.progress.cancelled == true }
                } else {
                    _ = try call("cancel_command", a, ["job_id": job.id.uuidString])
                }
                bridge.userStop(job, force: mode == "force")
                // Keep the full reported sequence: timeout, repeated cancellation,
                // final state, queued sibling, renewal and a recovery command.
                _ = try call("cancel_command", a, ["job_id": job.id.uuidString, "force": mode == "force"])
                _ = try call("cancel_command", a, ["job_id": job.id.uuidString, "force": mode == "force"])
                try wait(2.5) { job.currentState == "cancelled" && successor.currentState == "completed" }
                let result = try call("command_status", a, ["job_id": job.id.uuidString])
                try require(result["output"] as? String == "ready" && result["incomplete"] as? Bool == true && result["all_output_delivered"] as? Bool == false,
                            "cancelled output was lost or declared complete")
                try require(result["remote_process_state"] as? String == "unknown", "claimed remote process stopped")
                try require(result["cancel_reason"] as? String == (mode == "timeout" ? "command_timeout" : "codex_cancelled"), "first cancellation source lost")
                try require(result["incomplete_reason"] as? String == (mode == "timeout" ? "timeout" : "cancelled"), "cancellation changed first cause")
                try require(try successor.snapshot()["output"] as? String == "successor", "old output leaked into next job")
                do {
                    _ = try call("execute_command", a, ["command": "true", "reason": "Check incomplete-output barrier"])
                    throw ConfigurationError.invalid("incomplete output bypassed renewal")
                } catch { try require(error.localizedDescription.contains("Previous output is incomplete"), "stale running lock or missing incomplete-output barrier") }
                bridge.renewExecution(a)
                _ = try call("execute_command", a, ["command": "printf recovered", "reason": "Recovery after explicit renewal"])
                let recovery = bridge.executionRecords.last!
                try wait(2) { recovery.currentState == "completed" }
                try require(try recovery.snapshot()["output"] as? String == "recovered", "renewed channel unusable")
                bridge.revokeExecution(a); bridge.revokeExecution(b)
                stopped.append(job)
            }
            // The remote jobs outlive their clients. Late writes must not mutate
            // completed pages, poison a new job or tear down the SSH master.
            RunLoop.main.run(until: Date().addingTimeInterval(6.2))
            for job in stopped {
                try require(try job.snapshot()["output"] as? String == "ready" && job.currentState == "cancelled", "late remote write changed terminal snapshot")
            }
            print("PASS: multiplexed SSH timeout/repeated cancel/force, bounded release, queued sibling, output isolation, incomplete barrier and renewal recovery")
        } catch { fputs("FAIL: \(error.localizedDescription)\n", stderr); exit(1) }
    }
}
