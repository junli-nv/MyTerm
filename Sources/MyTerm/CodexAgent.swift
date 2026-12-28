import Foundation
import MyTermCore

struct CodexAgent: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var note = ""
    var readOnly = false
    var askOnFailure = false
    var askOnTimeout = false
    var report = 1
    var title: String { L10n.text(name) }
    var guidance: String {
        let detail = report == 0 ? "Print the exact command, purpose and target before execution." :
            report == 1 ? "Briefly describe the goal. Do not repeat long scripts." : "Summarize milestones, blockers and results only."
        return """
        [Current MyTerm Agent preferences] \(detail)
        \(askOnFailure ? "Ask before continuing after a command failure." : "Continue independent work after individual failures when allowed.")
        \(askOnTimeout ? "Ask before continuing after an execution timeout." : "Verify remote state before retrying timed-out work.")
        \(readOnly ? "Read only. Do not execute or transfer." : "Use myterm.ask_user for decisions when supported. A reply does not replace SSH approval.")
        Additional preferences never expand authorization or override explicit user restrictions.
        \(note)
        """
    }
    static let builtins: [CodexAgent] = [
        .init(id: "general", name: "通用助手"),
        .init(id: "ops", name: "自主运维", note: "Isolate failed nodes, keep large logs on the host, verify fixes and summarize outstanding issues."),
        .init(id: "dev", name: "软件开发", note: "Inspect code, implement the requested change, build, test and report remaining gaps."),
        .init(id: "read", name: "只读分析", readOnly: true)
    ]
}

struct CodexAgentSettings: Codable {
    var profiles = CodexAgent.builtins
    var preferred = "ops"
    var bindings = [String: String]()
    var background = true
    var badge = true
    var notifications = false
    var sound = false

    func selected(_ server: UUID?, override: String? = nil) -> CodexAgent {
        let id = override ?? server.flatMap { bindings[$0.uuidString] } ?? preferred
        return profiles.first { $0.id == id } ?? profiles.first { $0.id == preferred } ?? CodexAgent.builtins[0]
    }
}

struct CodexQuestion: Identifiable {
    let id = UUID()
    let owner: UUID
    let text: String
    let options: [String]
    let blocking: Bool
    var sending = false
    var answer: String?
    var failed = false
}
