import AppKit
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications
import MyTermCore

final class CodexNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = CodexNotifications()
    private weak var workspace: Workspace?
    func send(title: String, body: String, tab: UUID, workspace: Workspace?, preferences: CodexAgentSettings) {
        guard !ProcessInfo.processInfo.arguments.contains("--smoke-test") else { return }
        if preferences.sound { NSSound.beep() }
        guard preferences.notifications else { return }
        self.workspace = workspace
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body
        center.add(UNNotificationRequest(identifier: tab.uuidString, content: content, trigger: nil))
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        DispatchQueue.main.async {
            defer { completionHandler() }
            guard let id = UUID(uuidString: response.notification.request.identifier),
                  let workspace = self.workspace, workspace.sessions.contains(where: { $0.id == id }) else { return }
            workspace.selectedID = id
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

private final class CodexAgentEditorState: ObservableObject {
    @Published var draft = CodexAgentSettings()
    @Published var selected = "ops"
    @Published var tab = 0
    @Published var preview = false
    @Published var error = ""
    @Published var limits = CodexExecutionLimits()
}

struct CodexAgentEditor: View {
    @StateObject private var form = CodexAgentEditorState()
    @ObservedObject var bridge: CodexBridge
    let server: UUID?
    @Environment(\.dismiss) private var dismiss
    private var index: Int { form.draft.profiles.firstIndex { $0.id == form.selected } ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("Codex 配置")).font(.title2.bold())
            Picker("", selection: $form.tab) {
                Text(L10n.text("Agent 指令")).tag(0)
                Text(L10n.text("SSH 执行")).tag(1)
                Text(L10n.text("通知")).tag(2)
            }.pickerStyle(.segmented)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch form.tab {
                    case 0: profiles
                    case 1:
                        Toggle(L10n.text("后台任务完成后通知 Codex"), isOn: $form.draft.background)
                        Text(L10n.text("新连接生效。无法连接后台时使用状态查询。")).font(.caption)
                        CodexExecutionSettings(limits: $form.limits)
                    default:
                        Toggle(L10n.text("标签显示待回答数量"), isOn: $form.draft.badge)
                        Toggle(L10n.text("系统通知"), isOn: $form.draft.notifications)
                        Toggle(L10n.text("提示音"), isOn: $form.draft.sound)
                    }
                }.padding(6)
            }.scrollIndicators(.visible)
            if !form.error.isEmpty { Text(form.error).foregroundStyle(.red) }
            HStack {
                Button(L10n.text("取消")) { dismiss() }
                Spacer()
                Button(L10n.text("保存")) {
                    if form.draft.notifications && !bridge.agents.notifications && !ProcessInfo.processInfo.arguments.contains("--smoke-test") {
                        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
                    }
                    bridge.agents = form.draft; bridge.launchExecutionSettings = form.limits
                    dismiss()
                }.keyboardShortcut(.defaultAction)
                    .disabled((try? form.limits.validate()) == nil || form.draft.profiles.contains {
                        $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || $0.name.count > 60 ||
                        $0.note.utf8.count > 16384 || $0.note.contains("\0")
                    })
            }
        }.padding(20).frame(width: 600, height: 590)
            .onAppear {
                form.draft = bridge.agents; form.selected = form.draft.selected(server).id
                form.limits = bridge.launchExecutionSettings
            }
    }

    @ViewBuilder private var profiles: some View {
        Picker(L10n.text("默认模板"), selection: $form.draft.preferred) { choices }
        if let server {
            Picker(L10n.text("此 SSH 的模板"), selection: Binding(get: { form.draft.bindings[server.uuidString] ?? "" }, set: {
                form.draft.bindings[server.uuidString] = $0.isEmpty ? nil : $0
            })) {
                Text(L10n.text("跟随默认")).tag("")
                choices
            }
        }
        Divider()
        HStack {
            Picker(L10n.text("编辑模板"), selection: $form.selected) { choices }
            Button(L10n.text("复制")) {
                var copy = form.draft.profiles[index]
                copy.id = UUID().uuidString; copy.name = String(copy.title.prefix(48)) + " " + L10n.text("副本")
                form.draft.profiles.append(copy); form.selected = copy.id
            }
        }
        if let original = CodexAgent.builtins.first(where: { $0.id == form.selected }) {
            Button(L10n.text("恢复默认")) { form.draft.profiles[index] = original }
        } else {
            HStack {
                TextField(L10n.text("名称"), text: $form.draft.profiles[index].name)
                Button(L10n.text("删除"), role: .destructive) {
                    let old = form.selected
                    form.selected = "general"
                    if form.draft.preferred == old { form.draft.preferred = form.selected }
                    form.draft.bindings = form.draft.bindings.filter { $0.value != old }
                    form.draft.profiles.removeAll { $0.id == old }
                }
            }
        }
        TextEditor(text: $form.draft.profiles[index].note).font(.system(.body, design: .monospaced)).frame(height: 100)
        HStack {
            Button(L10n.text("导入 Markdown")) { loadText() }
            Button(L10n.text("导出")) { exportText() }
            Spacer()
            Button(L10n.text("预览指令")) { form.preview.toggle() }
        }
        Picker(L10n.text("汇报方式"), selection: $form.draft.profiles[index].report) {
            Text(L10n.text("完整")).tag(0); Text(L10n.text("简洁")).tag(1); Text(L10n.text("精简")).tag(2)
        }
        Toggle(L10n.text("命令失败后先询问"), isOn: $form.draft.profiles[index].askOnFailure)
        Toggle(L10n.text("硬超时后先询问"), isOn: $form.draft.profiles[index].askOnTimeout)
        if form.preview { Text(form.draft.profiles[index].guidance).textSelection(.enabled).font(.caption) }
    }
    private var choices: some View { ForEach(form.draft.profiles) { Text($0.title).tag($0.id) } }
    private func loadText() {
        let dialog = NSOpenPanel()
        dialog.allowedContentTypes = [.plainText, UTType(filenameExtension: "md") ?? .text]
        guard dialog.runModal() == .OK, let url = dialog.url else { return }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: 16385) ?? Data()
            guard data.count <= 16384, let text = String(data: data, encoding: .utf8), !text.contains("\0") else {
                form.error = L10n.text("请使用不超过 16 KiB 的 UTF-8 文本。"); return
            }
            form.draft.profiles[index].note = text; form.error = ""
        } catch { form.error = error.localizedDescription }
    }
    private func exportText() {
        let dialog = NSSavePanel(); dialog.nameFieldStringValue = "Agent.md"
        guard dialog.runModal() == .OK, let url = dialog.url else { return }
        do { try form.draft.profiles[index].note.write(to: url, atomically: true, encoding: .utf8) }
        catch { form.error = error.localizedDescription }
    }
}
