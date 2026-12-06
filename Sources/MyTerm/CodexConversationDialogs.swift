import AppKit
import MyTermCore

/// Presentation only. Mutations re-read the catalog and protect currently open threads.
enum CodexConversationDialogs {
    static func present(_ alert: NSAlert, completion: @escaping (NSApplication.ModalResponse) -> Void) {
        if let window = NSApp.keyWindow { alert.beginSheetModal(for: window, completionHandler: completion) }
        else { completion(alert.runModal()) }
    }
    static func name(title: String, value: String, detail: String, submit: String = "保存", completion: @escaping (String) -> Void) {
        let alert = NSAlert(); alert.messageText = L10n.text(title); alert.informativeText = detail
        let field = NSTextField(string: value); field.frame = NSRect(x: 0, y: 0, width: 340, height: 26)
        field.identifier = .init("codex.dialog.name"); alert.accessoryView = field; alert.window.initialFirstResponder = field
        alert.addButton(withTitle: L10n.text(submit)); alert.addButton(withTitle: L10n.text("取消"))
        present(alert) { response in
            guard response == .alertFirstButtonReturn else { return }
            (field.currentEditor() as? NSTextView)?.unmarkText()
            completion(field.currentEditor()?.string ?? field.stringValue)
        }
    }
    static func rename(_ record: CodexClusterConversation, model: CodexClusterModel, bridge: CodexBridge, workspace: Workspace) {
        name(title: "重命名对话", value: record.title, detail: L10n.text("同步更新 Codex 对话名称，保留 SSH 关联、历史和工作目录。")) { name in
            model.renameConversation(record.id, name: name, bridge: bridge) { saved in
                for tab in workspace.sessions where tab.codexThreadID == record.id { tab.label = "Codex · " + saved }
            }
        }
    }
    static func remove(_ record: CodexClusterConversation, model: CodexClusterModel, workspace: Workspace, completion: @escaping () -> Void) {
        let alert = NSAlert(); alert.messageText = L10n.text("移除对话记录：") + record.title
        alert.informativeText = L10n.text("仅移除这条 MyTerm 记录，保留其他对话、Codex 历史和本地文件。")
        alert.addButton(withTitle: L10n.text("移除记录")); alert.addButton(withTitle: L10n.text("取消"))
        alert.buttons.first?.keyEquivalent = ""; alert.buttons.last?.keyEquivalent = "\r"
        present(alert) { response in
            guard response == .alertFirstButtonReturn else { return }
            if model.removeConversation(record.id, openThreads: Set(workspace.sessions.compactMap(\.codexThreadID))) { completion() }
        }
    }
}
