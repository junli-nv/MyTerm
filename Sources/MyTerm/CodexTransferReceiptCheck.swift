import Foundation
import MyTermCore

extension CodexBackgroundCheck {
    // Exercise the app's stdio adapter and authenticated socket, not just bridge.read.
    static func checkTransfers(bridge: CodexBridge, owner: UUID, session: UUID, tab: TerminalSession, root: URL) throws {
        func require(_ condition: Bool, _ message: String) throws {
            if !condition { throw ConfigurationError.invalid("Transfer receipt: " + message) }
        }
        func waitFor(_ condition: () -> Bool) throws {
            let deadline = Date().addingTimeInterval(12)
            while !condition() && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.03)) }
            try require(condition(), "Timeout waiting for adapter or delivery")
        }
        func call(_ name: String, _ values: [String: Any], expectedError: String? = nil) throws -> [String: Any] {
            let adapter = Process(), input = Pipe(), output = Pipe()
            adapter.executableURL = Bundle.main.executableURL
            adapter.arguments = ["--smoke-test", "--myterm-mcp"]
            var env = ProcessInfo.processInfo.environment
            env["MYTERM_CODEX_ASSOCIATION"] = owner.uuidString
            adapter.environment = env
            adapter.standardInput = input
            adapter.standardOutput = output
            try adapter.run()
            defer { if adapter.isRunning { adapter.terminate() } }
            var args = values
            args["session_id"] = session.uuidString
            let request: [String: Any] = ["jsonrpc": "2.0", "id": 1, "method": "tools/call",
                "params": ["name": name, "arguments": args]]
            try input.fileHandleForWriting.write(contentsOf: JSONSerialization.data(withJSONObject: request) + Data([10]))
            try input.fileHandleForWriting.close()
            try waitFor { !adapter.isRunning }
            let data = output.fileHandleForReading.readDataToEndOfFile()
            guard let reply = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let result = reply["result"] as? [String: Any],
                  let text = (result["content"] as? [[String: String]])?.first?["text"] else {
                throw ConfigurationError.invalid("Malformed MCP response")
            }
            try require(result["isError"] as? Bool == (expectedError != nil), "\(name) unexpected MCP error flag, text=\(text.prefix(120))")
            if let expectedError {
                try require(text.contains(expectedError), "Missing error details")
                return [:]
            }
            return try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] ?? [:]
        }
        // Fill the shared history with settled command records in another
        // association. A real transfer must still be admitted at capacity.
        let sibling = UUID(), siblingTab = UUID()
        try bridge.grantExecution(session, limits: .init(alwaysAllow: false), association: sibling)
        bridge.ownExecution(sibling, tab: siblingTab)
        defer { bridge.releaseExecution(session, tab: siblingTab) }
        for _ in 0..<50 {
            let args = ["session_id": session.uuidString, "command": "true", "reason": "History fixture"]
            _ = try bridge.read("execute_command", arguments: args, client: sibling.uuidString)
            guard let record = bridge.executionRecords.last, record.state == "awaiting_approval" else {
                throw ConfigurationError.invalid("Unexpected approval in history fixture")
            }
            bridge.cancelExecution(record)
            RunLoop.main.run(until: Date().addingTimeInterval(0.09))
        }
        try require(bridge.executionRecords.count == 50, "History cap not exercised")
        let fm = FileManager.default
        let remote = root.appendingPathComponent("remote")
        let local = root.appendingPathComponent("local")
        for dir in [local, remote] { try fm.createDirectory(at: dir, withIntermediateDirectories: false) }
        let bytes = Data("PRIVATE_TRANSFER_FIXTURE".utf8)
        for direction in ["download", "upload"] {
            let download = direction == "download"
            let source = (download ? remote : local).appendingPathComponent(direction + ".md")
            let destination = download ? local : remote
            let file = destination.appendingPathComponent(source.lastPathComponent)
            try bytes.write(to: source)
            let args: [String: Any] = [download ? "remote_paths" : "local_paths": [source.path],
                download ? "local_directory" : "remote_directory": destination.path,
                "reason": "Explicit \(direction)", "conflict": "error", "exclude": [String]()]
            let tool = direction + "_items"
            let pending = try call(tool, args)
            guard let job = pending["job_id"] as? String,
                  let record = bridge.executionRecords.first(where: { $0.id.uuidString == job }) else {
                throw ConfigurationError.invalid("Missing transfer job ID")
            }
            try require(pending["state"] as? String == "awaiting_approval" &&
                pending["completion_delivery"] as? String == "turn/start" && !fm.fileExists(atPath: file.path),
                "Transfer started before approval or missing delivery mode")
            let quota = bridge.remainingExecutionCommands(owner)
            let duplicate = try call(tool, args)
            try require(duplicate["job_id"] as? String == job && bridge.remainingExecutionCommands(owner) == quota,
                        "Duplicate request created another job")
            let recent = try call("transfer_status", [:])
            try require((recent["jobs"] as? [[String: Any]])?.first?["job_id"] as? String == job, "Lost receipt recovery")
            let siblingJobs = try bridge.read("transfer_status", arguments: ["session_id": session.uuidString], client: sibling.uuidString)
            try require((siblingJobs["jobs"] as? [[String: Any]])?.isEmpty == true, "Sibling discovered transfer")
            bridge.renewExecution(owner)
            try require(record.currentState == "awaiting_approval", "Renew bypassed transfer approval")
            bridge.approveExecution(record)
            bridge.renewExecution(owner)
            try waitFor { tab.historySnapshot().text.contains("ACK_" + direction.uppercased()) }
            let completed = try call("transfer_status", ["job_id": job])
            let actual = try Data(contentsOf: file)
            try require(completed["state"] as? String == "completed" && actual == bytes, "Transfer or byte mismatch")
        }
        let failed = try call("download_items", ["remote_paths": [remote.appendingPathComponent("missing.md").path],
            "local_directory": local.path, "reason": "Missing source fixture"])
        guard let failedID = failed["job_id"] as? String,
              let missing = bridge.executionRecords.first(where: { $0.id.uuidString == failedID }) else {
            throw ConfigurationError.invalid("Missing failed job")
        }
        bridge.approveExecution(missing)
        try waitFor { tab.historySnapshot().text.contains("ACK_FAILURE") }
        let status = try call("transfer_status", ["job_id": failedID])
        try require(status["state"] as? String == "failed" && status["job_id"] as? String == failedID &&
                    (status["error"] as? String)?.isEmpty == false, "Failed job lost error or ID")
        _ = try call("transfer_status", ["job_id": UUID().uuidString], expectedError: "Unknown transfer")
        print("PASS: stdio MCP upload/download, lost receipt, duplicate, approval, SFTP bytes and async completion")
    }
}
