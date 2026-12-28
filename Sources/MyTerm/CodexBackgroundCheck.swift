import AppKit
import MyTermCore

/// Synthetic provider + real CLI, isolated thread, real loopback SSH master.
/// The test has its own descriptor. Never read the installed app's descriptor.
enum CodexBackgroundCheck {
    static func run(controlPath: String) {
        do { try exercise(controlPath); exit(0) }
        catch { print("FAIL: \(error)"); exit(1) }
    }

    private static func exercise(_ controlPath: String) throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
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
            limits: .init(alwaysAllow: true), profile: CodexAgent.builtins[1], valid: { true }, opened: {})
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
        func call(_ name: String, _ extra: [String: Any]) throws -> [String: Any] {
            var args = extra; args["session_id"] = ssh.id.uuidString
            return try bridge.read(name, arguments: args, client: id.uuidString)
        }
        for marker in ["FIRST_PROBE", "SECOND_PROBE"] {
            let r = try call("execute_command", ["command": "sleep 5; printf \(marker)", "reason": "parallel query", "independent": true])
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
        try wait("Completion acknowledgement timeout") {
            bridge.executionRecords.allSatisfy { !$0.isRunning && $0.deliveredOffset > 0 }
        }
        try wait("No automatic continuation") { tab.historySnapshot().text.contains("ACK_JOBS") }
        _ = try call("ask_user", ["question": "Which node?", "options": ["NODE_ALPHA", "NODE_BETA"]])
        guard let question = bridge.questions.first else { throw ConfigurationError.invalid("Missing question") }
        bridge.answer(question, text: "NODE_BETA")
        try wait("Answer did not reach the same thread") { tab.historySnapshot().text.contains("ACK_ANSWER") }
        try checkTransfers(bridge: bridge, owner: id, session: ssh.id, tab: tab, root: root)
        bridge.revokeExecution(id)
        try require(!bridge.usesPush(id), "Revoke retained channel")
        bridge.renewExecution(id)
        try require(bridge.usesPush(id), "Renew lost channel")
        print("PASS: actual App Server, native TUI, parallel SSH, automatic continuation, question and renewal")
    }
}
