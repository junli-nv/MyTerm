import AppKit
import SwiftUI
import MyTermCore

/// Browsing management never changes the conversation selected for launch.
struct CodexConversationPicker: View {
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var model: CodexClusterModel
    @ObservedObject var selection: CodexChooserState
    @ObservedObject var workspace: Workspace
    @ObservedObject var bridge: CodexBridge
    let create: () -> Void
    var target: TerminalSession? { workspace.sessions.first { $0.id == selection.selected && $0.server != nil } }
    var records: [CodexClusterConversation] {
        let query = (selection.managing ? selection.managementSearch : selection.search).trimmingCharacters(in: .whitespacesAndNewlines)
        return model.catalog.conversations.filter { record in
            let matchesSSH: Bool
            if selection.managing {
                matchesSSH = selection.managementSSH == "all" || (selection.managementSSH == "none" ? record.sshBindings?.isEmpty != false : record.sshBindings?.contains { $0.id.uuidString == selection.managementSSH } == true)
            } else {
                matchesSSH = selection.allConversations || (target?.sourceServer.map { server in record.sshBindings?.contains { $0.id == server.id } == true } ?? false)
            }
            return matchesSSH && (query.isEmpty || record.title.localizedStandardContains(query))
        }.sorted { $0.lastOpened > $1.lastOpened }
    }
    var current: CodexClusterConversation? {
        model.catalog.conversations.first { $0.id == (selection.managing ? selection.managementID : selection.conversationID) }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if selection.managing {
                Text("对话管理").font(.title2.bold())
                HStack {
                    Picker("SSH", selection: $selection.managementSSH) {
                        Text("全部 SSH").tag("all")
                        Text("尚未关联 SSH").tag("none")
                        ForEach(knownBindings) { Text($0.name).tag($0.id.uuidString) }
                    }.frame(maxWidth: 230)
                    TextField("搜索对话名称", text: $selection.managementSearch).accessibilityIdentifier("codex.conversations.search")
                }
            } else {
                Text("新建或选择对话").font(.headline).accessibilityIdentifier("codex.step.conversation")
                Picker("显示", selection: $selection.allConversations) {
                    Text("此 SSH 的对话").tag(false)
                    Text("全部对话").tag(true)
                }.pickerStyle(.segmented).frame(maxWidth: 360)
                HStack {
                    TextField("搜索对话名称", text: $selection.search).accessibilityIdentifier("codex.conversations.search")
                    action("新建对话", "new", create)
                }
            }
            if selection.managing { managementActions }
            if selection.managing {
                CodexConversationTable(records: records, checks: model.checks, selectedID: $selection.managementID)
                if let current { CodexConversationStatus(check: model.checks[current.id]) }
            } else { conversationRows }
            if !selection.managing, selection.creating {
                Text(L10n.text("新建对话：") + selection.conversationTitle).font(.headline).fixedSize(horizontal: false, vertical: true)
            }
            if let current, selection.managing || selection.resume { recovery(current) }
            if selection.managing {
                Text("按 SSH 自动整理使用记录，无需手工分组。移除记录仅影响 MyTerm 列表，保留 Codex 历史和工作文件。")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                DisclosureGroup("存储位置") { CodexClusterManagement(clusters: model, selection: selection) }
            }
        }
    }
    private var knownBindings: [CodexSSHBinding] {
        var result: [UUID: CodexSSHBinding] = [:]
        for record in model.catalog.conversations.sorted(by: { $0.lastOpened < $1.lastOpened }) {
            for binding in record.sshBindings ?? [] { result[binding.id] = binding }
        }
        for session in workspace.sessions { if let server = session.sourceServer { result[server.id] = .init(id: server.id, name: session.label, host: server.host) } }
        return result.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    private var conversationRows: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(records) { record in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top, spacing: 10) {
                            CodexCatalogButton(title: ((current?.id == record.id && (selection.managing || selection.resume)) ? "● " : "○ ") + record.title,
                                identifier: "codex.conversation." + record.id) {
                                if selection.managing { selection.managementID = record.id }
                                else { selection.selectConversation(record.id); selection.creating = false }
                            }.frame(minWidth: 100, maxWidth: .infinity, minHeight: 28, alignment: .leading)
                            Text(record.lastOpened, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        if let binding = record.sshBindings?.last {
                            Text(L10n.text("最近关联 SSH：") + binding.name).font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } else { Text("尚未关联 SSH").font(.caption).foregroundStyle(.secondary) }
                        CodexConversationStatus(check: model.checks[record.id])
                        Divider()
                    }
                }
                if records.isEmpty { Text("暂无匹配对话，可新建或切换到全部对话。").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.frame(minHeight: 100, idealHeight: selection.managing ? 260 : 150, maxHeight: selection.managing ? 340 : 190)
            .scrollIndicators(.visible)
    }
    private var managementActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack { actionButtons }
            VStack(alignment: .leading) { actionButtons }
        }
    }
    @ViewBuilder private var actionButtons: some View {
        action("新建对话", "new", create)
        action("重命名", "rename", enabled: current != nil && model.checks[current?.id ?? ""] != .missing) {
            if let current { CodexConversationDialogs.rename(current, model: model, bridge: bridge, workspace: workspace) }
        }
        action("移除记录…", "remove", enabled: current != nil && !workspace.sessions.contains { $0.codexThreadID == current?.id }) {
            if let current { CodexConversationDialogs.remove(current, model: model, workspace: workspace) {
                if selection.conversationID == current.id { selection.resume = false; selection.conversationID = nil; selection.creating = false }
                selection.managementID = nil
            } }
        }
        action("刷新对话", "refresh", enabled: !records.isEmpty) { model.refresh(recordIDs: Set(records.map(\.id)), bridge: bridge) }
    }
    @ViewBuilder private func recovery(_ record: CodexClusterConversation) -> some View {
        if model.checks[record.id] == .missing {
            Text("未找到该 Codex 对话。可重试检查、移除记录或新建独立对话；原历史不会自动恢复。")
                .foregroundStyle(.orange).font(.caption).fixedSize(horizontal: false, vertical: true)
            HStack {
                action("重试检查", "retry") { model.refresh(conversationID: record.id, bridge: bridge) }
                action("新建独立对话", "replace", create)
            }
        } else if selection.managing {
            action("重试检查", "retry") { model.refresh(conversationID: record.id, bridge: bridge) }
        }
    }
    private func action(_ title: String, _ id: String, enabled: Bool = true, _ callback: @escaping () -> Void) -> some View {
        CodexCatalogButton(title: L10n.text(title), identifier: "codex.conversations." + id, enabled: enabled, action: callback)
            .frame(width: CodexCatalogButton.preferredWidth(L10n.text(title)), height: 26)
    }
}
