import AppKit
import SwiftUI
import MyTermCore

/// Synthetic provider + real CLI, isolated thread, real loopback SSH master.
/// The test has its own descriptor. Never read the installed app's descriptor.
enum CodexBackgroundCheck {
    static func run(controlPath: String) {
        do { try exercise(controlPath); exit(0) }
        catch { print("FAIL: \(error)"); exit(1) }
    }

    private static func exercise(_ controlPath: String) throws {
        NSApplication.shared.setActivationPolicy(.accessory)
        let env = ProcessInfo.processInfo.environment
        guard let home = env["CODEX_HOME"], let binary = env["MYTERM_TEST_CODEX"],
              home.hasPrefix("/private/tmp/myterm-exec-"), env["MYTERM_TEST_CODEX_DESCRIPTOR"] == home + "/bridge.json"
        else { throw ConfigurationError.invalid("Missing isolated environment") }
        let root = URL(fileURLWithPath: home)
        func require(_ ok: Bool, _ message: String) throws {
            if !ok { throw ConfigurationError.invalid(message) }
        }
        func wait(_ label: String, _ seconds: TimeInterval = 12, _ condition: () -> Bool) throws {
            let deadline = Date().addingTimeInterval(seconds)
            while !condition() && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.04)) }
            try require(condition(), label)
        }
        let client = try CodexThreadClient(executable: binary, environment: env)
        let thread = try client.create(directory: home, name: "Background fixture")
        client.close()
        let workspace = Workspace(applicationSupportDirectory: root.appendingPathComponent("workspace"))
        let target = Server(host: "127.0.0.1")
        let context = try SSHLaunchContext(server: target)
        try FileManager.default.createSymbolicLink(atPath: context.controlPath, withDestinationPath: controlPath)
        let ssh = TerminalSession(label: "Fixture", executable: "/bin/false", arguments: [], server: target, context: context)
        ssh.isRunning = true; workspace.sessions = [ssh]
        let bridge = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
        defer { workspace.stopAll(); bridge.stop() }
        bridge.connection.executable = binary
        bridge.start()
        let launch = CodexConversationLaunch(threadID: thread, directory: home, label: "Fixture", isNew: true)
        bridge.launchConversation(launch, target: ssh.id, history: false, execute: true,
            limits: .init(minutes: 60, alwaysAllow: true), profile: CodexAgent.builtins[1], valid: { true }, opened: {})
        try wait("Tab failed to launch", 30) { !bridge.busy }
        guard let tab = workspace.selected, tab.codexThreadID == thread else { throw ConfigurationError.invalid(bridge.message) }
        let id = bridge.executionID(for: ssh.id, tab: tab.id)
        try require(bridge.usesPush(id), "Unexpected fallback to polling")
        tab.start()
        defer {
            let diagnostic = tab.historySnapshot().text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !diagnostic.contains("ACK_ANSWER") { print("Synthetic TUI", tab.isRunning, diagnostic.suffix(650)) }
        }
        try wait("Native TUI did not show the first simulated response") { tab.historySnapshot().text.contains("ACK_START") }
        guard var channel = bridge.backgroundTestChannel(id) else { throw ConfigurationError.invalid("Missing controller") }
        func rpc(_ tool: String, _ arguments: [String: Any] = [:], denied: Bool = false) throws -> [String: Any] {
            var response: [String: Any]?
            try channel.checkTool(tool, arguments: arguments) { response = $0 }
            try wait("No App Server MCP response for \(tool)") { response != nil }
            guard let result = response?["result"] as? [String: Any],
                  let text = (result["content"] as? [[String: Any]])?.first?["text"] as? String else {
                throw ConfigurationError.invalid("MCP RPC error: \(String(describing: response?["error"]))")
            }
            if denied {
                try require(result["isError"] as? Bool == true && text.contains("inactive or expired"), "Revoked execution accepted")
                return [:]
            }
            try require(result["isError"] as? Bool != true, "MCP rejected \(tool): \(text.prefix(120))")
            return try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] ?? [:]
        }
        func verifyBinding(_ active: Bool) throws {
            let reply = try rpc("list_sessions")
            let sessions = reply["sessions"] as? [[String: Any]]
            let grant = sessions?.first?["execution_authorization"] as? [String: Any]
            try require(sessions?.count == 1 && sessions?.first?["id"] as? String == ssh.id.uuidString &&
                        (reply["connection_instructions"] as? String)?.contains(ssh.id.uuidString) == true &&
                        grant?["active"] as? Bool == active, "App Server lost the SSH tab association or grant")
        }
        try verifyBinding(true)
        let probe = ["session_id": ssh.id.uuidString, "command": "printf AUTH_OK", "reason": "Renewal fixture"]
        bridge.revokeExecution(id)
        try verifyBinding(false)
        _ = try rpc("execute_command", probe, denied: true)
        try require(bridge.executionRecords.isEmpty, "Denied request created a job")
        try pressRenew(bridge, session: ssh.id, tab: tab.id)
        try verifyBinding(true)
        print("PASS: actual App Server MCP binding, revoke, denied execution and renewal")
        func call(_ name: String, _ extra: [String: Any]) throws -> [String: Any] {
            var args = extra; args["session_id"] = ssh.id.uuidString
            return try bridge.read(name, arguments: args, client: id.uuidString)
        }
        for marker in ["FIRST_PROBE", "SECOND_PROBE"] {
            let r = try rpc("execute_command", ["session_id": ssh.id.uuidString, "command": "sleep 5; printf \(marker)", "reason": "parallel query", "independent": true])
            try require(r["completion_delivery"] as? String == "turn/start", "Missing push mode")
        }
        try require(bridge.executionRecords.filter(\.isRunning).count == 2, "Independent jobs serialized")
        do {
            _ = try call("execute_command", ["command": "true", "reason": "Serial barrier"])
            throw ConfigurationError.invalid("Serial command overlapped")
        } catch { try require(error.localizedDescription.contains("already running"), "Serial command was not fenced") }
        tab.terminal.send(txt: "EXTRA_INSTRUCTION")
        RunLoop.main.run(until: Date().addingTimeInterval(0.25))
        tab.terminal.send(txt: "\r")
        try wait("New input blocked behind SSH probes", 4) { tab.historySnapshot().text.contains("ACK_EXTRA") }
        try require(bridge.executionRecords.filter(\.isRunning).count == 2, "Additional instruction arrived after jobs finished")
        let originals = bridge.executionRecords.map { ($0.id, $0.authorization, $0.process) }
        try pressRenew(bridge, session: ssh.id, tab: tab.id)
        bridge.renewExecution(id, owner: tab.id, limits: .init(minutes: 300, commands: 420, alwaysAllow: true))
        try require(bridge.executionRecords.count == 2 && bridge.remainingExecutionCommands(id) == 420 &&
                    zip(bridge.executionRecords, originals).allSatisfy { job, old in
                        job.id == old.0 && job.authorization == old.1 && job.process === old.2 &&
                        job.isRunning && job.process?.progress.cancelled == false
                    }, "Renew or Apply cancelled/replaced a live SSH job")
        try wait("Completion acknowledgement timeout") {
            bridge.executionRecords.allSatisfy { !$0.isRunning && $0.deliveredOffset > 0 }
        }
        try wait("No automatic continuation") { tab.historySnapshot().text.contains("ACK_JOBS") }
        print("PASS: toolbar renewal + 300-minute settings kept both SSH jobs and completion delivery")
        _ = try call("ask_user", ["question": "Which node?", "options": ["NODE_ALPHA", "NODE_BETA"]])
        guard let question = bridge.questions.first else { throw ConfigurationError.invalid("Missing question") }
        bridge.renewExecution(id)
        guard bridge.questions.first?.id == question.id else { throw ConfigurationError.invalid("Renew lost question") }
        bridge.answer(question, text: "NODE_BETA")
        try wait("Answer did not reach the same thread") { tab.historySnapshot().text.contains("ACK_ANSWER") }
        try checkTransfers(bridge: bridge, owner: id, session: ssh.id, tab: tab, root: root)
        bridge.revokeExecution(id)
        try require(!bridge.usesPush(id), "Revoke retained channel")
        bridge.renewExecution(id)
        try require(bridge.usesPush(id), "Renew lost channel")
        workspace.close(tab)
        try require(channel.closed && bridge.executionGrants[id] == nil, "Closing tab retained its grant")
        let resume = CodexConversationLaunch(threadID: thread, directory: home, label: "Restored", isNew: false)
        bridge.launchConversation(resume, target: ssh.id, history: false, execute: true,
            limits: .init(minutes: 60, alwaysAllow: false), profile: CodexAgent.builtins[1], valid: { true }, opened: {})
        try wait("Restore failed", 30) { !bridge.busy }
        guard let restored = workspace.selected, restored.codexThreadID == thread, restored.id != tab.id else {
            throw ConfigurationError.invalid("Missing resumed tab")
        }
        let newID = bridge.executionID(for: ssh.id, tab: restored.id)
        guard newID != id, let newChannel = bridge.backgroundTestChannel(newID) else {
            throw ConfigurationError.invalid("Restore lost the new association")
        }
        channel = newChannel
        restored.start()
        do {
            try wait("Old conversation did not render") { restored.historySnapshot().text.contains("ACK_FAILURE") }
        } catch {
            print("Restored synthetic TUI", restored.isRunning, restored.historySnapshot().text.suffix(700))
            throw error
        }
        try verifyBinding(true)
        let sibling = UUID()
        try bridge.grantExecution(ssh.id, limits: .init(minutes: 120, commands: 7), association: sibling)
        let siblingDeadline = bridge.executionGrants[sibling]
        guard let expiry = bridge.executionGrants[newID] else { throw ConfigurationError.invalid("Missing restored grant") }
        bridge.reconcileExecution(now: expiry)
        try verifyBinding(false)
        _ = try rpc("execute_command", probe, denied: true)
        try pressRenew(bridge, session: ssh.id, tab: restored.id)
        try verifyBinding(true)
        let pending = try rpc("execute_command", probe)
        guard pending["state"] as? String == "awaiting_approval", let job = bridge.executionRecords.last,
              job.associationID == newID, job.id.uuidString == pending["job_id"] as? String, job.process == nil else {
            throw ConfigurationError.invalid("Renew changed approval mode or routed to wrong tab")
        }
        bridge.approveExecution(job)
        try wait("Renewed command never completed") { !job.isRunning && job.deliveredOffset > 0 }
        let output = try rpc("command_status", ["session_id": ssh.id.uuidString, "job_id": job.id.uuidString, "offset": 0])
        try require(output["state"] as? String == "completed" && bridge.remainingExecutionCommands(newID) == 999,
                    "Wrong job state or quota after renewal")
        try require(output["output"] as? String == "AUTH_OK" && output["exit_code"] as? Int == 0 &&
                    bridge.remainingExecutionCommands(sibling) == 7 && bridge.executionGrants[sibling] == siblingDeadline,
                    "Renewed command result or sibling grant incorrect")
        print("PASS: restored thread, expiry, toolbar Renew, per-command approval, exact SSH output and sibling isolation")
        print("PASS: actual App Server, native TUI, parallel SSH, automatic continuation, question and renewal")
    }

    private static func pressRenew(_ bridge: CodexBridge, session: UUID, tab: UUID) throws {
        let host = NSHostingView(rootView: CodexExecutionBar(bridge: bridge, sessionID: session, codexTabID: tab))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1150, height: 40),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        // Renew is the first control after the native SSH target field.
        func targetField(_ view: NSView) -> NSView? {
            if view.identifier?.rawValue == "codex.current.ssh" { return view }
            for child in view.subviews {
                if let field = targetField(child) { return field }
            }
            return nil
        }
        guard let field = targetField(host) else { throw ConfigurationError.invalid("Missing toolbar target") }
        let frame = field.convert(field.bounds, to: nil)
        let point = NSPoint(x: frame.maxX + 25, y: frame.midY)
        let now = ProcessInfo.processInfo.systemUptime
        func click(_ type: NSEvent.EventType, _ n: Int) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: now + Double(n) * 0.01,
                windowNumber: window.windowNumber, context: nil, eventNumber: n, clickCount: 1, pressure: n == 1 ? 1 : 0)!
        }
        NSApp.postEvent(click(.leftMouseUp, 2), atStart: true)
        window.sendEvent(click(.leftMouseDown, 1))
        if let up = NSApp.nextEvent(matching: .leftMouseUp, until: .now, inMode: .default, dequeue: true) {
            window.sendEvent(up)
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
    }
}
