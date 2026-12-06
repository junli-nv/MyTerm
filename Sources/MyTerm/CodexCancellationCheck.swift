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
                if mode == "timeout" {
                    try wait(2) { job.process?.progress.cancelled == true }
                } else {
                    _ = try call("cancel_command", a, ["job_id": job.id.uuidString])
                }
                // Keep the full reported sequence: timeout, repeated cancellation,
                // final state, queued sibling, renewal and a recovery command.
                _ = try call("cancel_command", a, ["job_id": job.id.uuidString, "force": mode == "force"])
                _ = try call("cancel_command", a, ["job_id": job.id.uuidString, "force": mode == "force"])
                try wait(2.5) { job.currentState == "cancelled" && successor.currentState == "completed" }
                let result = try call("command_status", a, ["job_id": job.id.uuidString])
                try require(result["output"] as? String == "ready" && result["incomplete"] as? Bool == true && result["all_output_delivered"] as? Bool == false,
                            "cancelled output was lost or declared complete")
                try require(result["remote_process_state"] as? String == "unknown", "claimed remote process stopped")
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
