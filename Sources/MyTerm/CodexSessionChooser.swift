import AppKit
import SwiftUI
import MyTermCore
import Combine

/// SSH first. The launch selection and management browsing have separate state.
private final class CodexSessionChooserState: ObservableObject {
    @Published var overrideAgent: String?
    @Published var agentSettings = false
}

struct CodexSessionChooser: View {
    @StateObject private var panel = CodexSessionChooserState()
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var workspace: Workspace
    @ObservedObject var bridge: CodexBridge
    @Environment(\.dismiss) private var dismiss
    private var profile: CodexAgent { bridge.agents.selected(target?.sourceServer?.id, override: panel.overrideAgent) }
    private var selectedLimits: CodexExecutionLimits { selection.inheritDefaults ? bridge.launchExecutionSettings : selection.customLimits }
    @StateObject private var clusters: CodexClusterModel
    @StateObject private var selection: CodexChooserState
    init(workspace: Workspace, bridge: CodexBridge, selection: CodexChooserState = CodexChooserState(), model: CodexClusterModel? = nil) {
        self.workspace = workspace; self.bridge = bridge
        _selection = StateObject(wrappedValue: selection)
        _clusters = StateObject(wrappedValue: model ?? CodexClusterModel(root: workspace.credentialStore.directory.deletingLastPathComponent()))
    }
    private var target: TerminalSession? { workspace.sessions.first { $0.id == selection.selected && $0.server != nil } }
    private var record: CodexClusterConversation? { clusters.catalog.conversations.first { $0.id == selection.conversationID } }
    private var changingTarget: Bool {
        guard selection.resume, let previous = record?.sshBindings?.last, let server = target?.sourceServer else { return false }
        return previous.id != server.id
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                navigation("启动对话", "launch", managing: false)
                navigation("对话管理", "manage", managing: true)
                Spacer()
            }.padding(.horizontal, 24).padding(.vertical, 12)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !selection.managing { sshChoices }
                    CodexConversationPicker(model: clusters, selection: selection, workspace: workspace, bridge: bridge, create: create)
                        .disabled(!selection.managing && target?.isRunning != true)
                    if !selection.managing {
                        targetSummary
                        HStack {
                            Picker("Agent", selection: Binding(get: { profile.id }, set: { panel.overrideAgent = $0 })) {
                                ForEach(bridge.agents.profiles) { Text($0.title).tag($0.id) }
                            }
                            .disabled(target == nil)
                            Button(L10n.text("管理模板")) { panel.agentSettings = true }
                        }
                        .onChange(of: selection.selected) { _, _ in panel.overrideAgent = nil }
                        .sheet(isPresented: $panel.agentSettings) {
                            CodexAgentEditor(bridge: bridge, server: target?.sourceServer?.id)
                        }
                        DisclosureGroup("读取与执行设置", isExpanded: $selection.executionExpanded) { executionSettings }
                    }
                    if !clusters.message.isEmpty { Text(L10n.text(clusters.message)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true) }
                    if !bridge.message.isEmpty { Text(L10n.text(bridge.message)).font(.caption).fixedSize(horizontal: false, vertical: true) }
                }.padding(24)
            }.scrollIndicators(.visible).disabled(clusters.busy || bridge.busy)
            Divider()
            footer
        }.frame(minWidth: 640, idealWidth: 780, maxWidth: .infinity, minHeight: 480, idealHeight: 720, maxHeight: .infinity)
            .environment(\.locale, language.locale)
            .onAppear {
                selection.inheritDefaults = true; selection.customLimits = bridge.launchExecutionSettings
                selection.selected = nil; selection.includeHistory = false; selection.execute = true
                selection.resume = false; selection.conversationID = nil; selection.creating = false
                selection.managing = false; selection.managementID = nil; selection.allConversations = false; selection.search = ""
            }
            .onDisappear { clusters.cancelLaunch() }
            .onReceive(bridge.$launchGeneration.dropFirst()) { _ in dismiss() }
            .onReceive(Publishers.MergeMany(workspace.sessions.filter { $0.server != nil }.map { $0.objectWillChange })) { _ in
                selection.objectWillChange.send()
            }
            .onChange(of: selection.selected) { _, _ in
                // A deliberately selected cross-target conversation remains visible.
                if selection.resume, let record, let id = target?.sourceServer?.id,
                   record.sshBindings?.contains(where: { $0.id == id }) != true { selection.allConversations = true }
            }
    }
    private func navigation(_ title: String, _ id: String, managing: Bool) -> some View {
        CodexCatalogButton(title: L10n.text(title), identifier: "codex.page." + id) {
            selection.managing = managing
        }.frame(width: CodexCatalogButton.preferredWidth(L10n.text(title)), height: 28)
            .background(selection.managing == managing ? Color.accentColor.opacity(0.12) : Color.clear).clipShape(RoundedRectangle(cornerRadius: 6))
    }
    private var sshChoices: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择本次 SSH 会话").font(.headline).accessibilityIdentifier("codex.step.ssh")
            ForEach(workspace.sessions.filter { $0.server != nil }) { session in
                CodexSSHChoice(session: session, selected: selection.selected == session.id) { selection.selected = session.id }
            }
            if !workspace.sessions.contains(where: { $0.server != nil }) { Text("当前没有 SSH 标签。请先打开需要分析的会话。") }
            Text("确认启动即允许 Codex 按任务需要读取所选 SSH 标签。默认不回溯已有输出。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    @ViewBuilder private var targetSummary: some View {
        if changingTarget, let previous = record?.sshBindings?.last, let target {
            VStack(alignment: .leading, spacing: 5) {
                Text("本次将更换执行目标").font(.headline)
                Text(previous.name + " → " + target.label).fixedSize(horizontal: false, vertical: true)
                Text("保留原对话历史和名称，旧输出属于原集群。启动后关联本次目标，不自动重放旧命令。")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
            }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 7))
                .accessibilityIdentifier("codex.target.changed")
        } else if target == nil { Text("请先选择 SSH 会话。").foregroundStyle(.secondary) }
        else if target?.isRunning != true { Text("所选 SSH 已断开，请先重新连接。").foregroundStyle(.orange) }
        if selection.resume, let record {
            Text(L10n.text("继续对话：") + record.title).font(.caption).fixedSize(horizontal: false, vertical: true)
        }
    }
    private var executionSettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("接入时读取已有输出", isOn: $selection.includeHistory)
            Text("默认关闭：接入后等待你的任务，从后续命令开始分析。需要回溯排查时再开启；不影响执行命令的完整输出读取。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if selection.includeHistory { CodexHistoryLimits(bridge: bridge) }
            Toggle("允许执行 SSH 命令", isOn: Binding(get: { selection.execute && !profile.readOnly }, set: { selection.execute = $0 })).disabled(profile.readOnly)
            if selection.execute && !profile.readOnly {
                Toggle(L10n.text("使用 SSH 执行默认设置"), isOn: $selection.inheritDefaults)
                if !selection.inheritDefaults {
                    Text(L10n.text("仅本次启动生效，不修改默认设置。")).font(.caption)
                    CodexExecutionSettings(limits: $selection.customLimits)
                } else {
                    let limits = selectedLimits
                    Text("\(limits.minutes) min · \(limits.commands) × \(limits.commandBytes) B · \(limits.softTimeoutSeconds) / \(limits.timeoutSeconds) s · \(limits.outputMiB) MiB · SFTP \(limits.transferTimeoutSeconds) s · " + L10n.text(limits.alwaysAllow ? "本会话始终允许" : "每条命令确认"))
                        .font(.caption).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("默认启用命令执行；取消勾选可保持只读。请核对审批模式。独立通道不共享当前终端目录或 tmux 状态。")
                .font(.caption).fixedSize(horizontal: false, vertical: true)
        }
    }
    private var canStart: Bool {
        target?.isRunning == true && !clusters.busy && !bridge.busy &&
            (profile.readOnly || !selection.execute || (try? selectedLimits.validate()) != nil) &&
            (selection.resume ? record != nil && clusters.checks[record!.id] != .missing && !workspace.sessions.contains { $0.codexThreadID == record!.id } : selection.creating)
    }
    @ViewBuilder private var footer: some View {
        if selection.managing {
            HStack {
                Button("返回启动页") { selection.managing = false }
                Spacer()
                CodexCatalogButton(title: L10n.text("使用此对话"), identifier: "codex.conversations.use",
                    enabled: !clusters.busy && selection.managementID != nil && clusters.checks[selection.managementID ?? ""] != .missing) {
                    guard let id = selection.managementID, clusters.catalog.conversations.contains(where: { $0.id == id }) else { return }
                    selection.selectConversation(id); selection.creating = false; selection.allConversations = true; selection.search = ""; selection.managing = false
                }.frame(width: 140, height: 28)
            }.padding(.horizontal, 24).padding(.vertical, 16)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if let target { Text(L10n.text("本次目标：") + target.label).font(.caption).lineLimit(2) }
                CodexLaunchActions(enabled: canStart, title: changingTarget ? "在所选 SSH 继续" : selection.resume ? "继续对话" : "新建并启动",
                    cancel: { clusters.cancelLaunch(); dismiss() }, launch: launch)
                    .frame(height: 28)
            }.padding(.horizontal, 24).padding(.vertical, 14)
        }
    }
    private func create() {
        let managing = selection.managing
        guard managing || target?.isRunning == true else { return }
        let label = String((target?.label ?? L10n.text("新对话")).filter { !$0.isNewline && !$0.isASCIIControl }.prefix(100))
        let suggestion = (try? clusters.catalog.suggestedTitle(label)) ?? L10n.text("新对话")
        let detail = (target.map { L10n.text("本次目标：") + $0.label + "\n" } ?? "") + L10n.text("根据所选 SSH 名称预填，可以修改。新对话不继承其他对话历史。")
        CodexConversationDialogs.name(title: "新建对话", value: suggestion, detail: detail, submit: managing ? "创建对话" : "创建并启动") { input in
            do {
                let name = try CodexClusterCatalog.validatedName(input)
                if managing {
                    bridge.checkLogin(loginIfNeeded: true, shouldContinue: { !clusters.cancelled }) {
                        clusters.prepare(clusterID: nil, conversationID: nil, title: name, serverID: nil, bridge: bridge) { conversation in
                            selection.managementSearch = ""; selection.managementSSH = "all"; selection.managementID = conversation.threadID
                        }
                    }
                } else {
                    selection.conversationTitle = name; selection.beginNewConversation(); selection.creating = true
                    launch()
                }
            } catch { clusters.message = error.localizedDescription }
        }
    }
    private func launch() {
        guard canStart, let selected = target, let server = selected.sourceServer else { return }
        guard bridge.configurationIssue == nil else { bridge.message = bridge.configurationIssue ?? ""; return }
        if !bridge.enabled { bridge.start() }
        let includeHistory = selection.includeHistory, execute = selection.execute, limits = selectedLimits
        let selectedProfile = profile
        let existing = selection.resume ? selection.conversationID : nil
        let binding = CodexSSHBinding(id: server.id, name: selected.label, host: server.host)
        bridge.checkLogin(loginIfNeeded: true, shouldContinue: { !clusters.cancelled && selected.isRunning && selection.selected == selected.id }) {
            guard selected.isRunning, selection.selected == selected.id else { return }
            clusters.prepare(clusterID: nil, conversationID: existing, title: selection.conversationTitle, serverID: server.id, bridge: bridge) { conversation in
                guard selected.isRunning, workspace.sessions.contains(where: { $0.id == selected.id }), selection.selected == selected.id else {
                    clusters.message = "所选 SSH 已断开，请先重新连接。"; return
                }
                bridge.launchConversation(conversation, target: selected.id, history: includeHistory,
                    execute: execute, limits: limits, profile: selectedProfile, valid: {
                        !clusters.cancelled && selected.isRunning && selection.selected == selected.id &&
                        workspace.sessions.contains(where: { $0 === selected })
                    }, opened: { _ = clusters.recordSSH(binding, conversationID: conversation.threadID) })
            }
        }
    }
}

private struct CodexSSHChoice: View {
    @ObservedObject var session: TerminalSession
    let selected: Bool
    let choose: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            CodexCatalogButton(title: (selected ? "● " : "○ ") + session.label + " · " + (session.server?.host ?? ""),
                identifier: "codex.ssh." + session.id.uuidString, enabled: session.isRunning, action: choose)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            if !session.isRunning { Text("SSH 已断开").font(.caption).foregroundStyle(.secondary) }
        }
    }
}

private extension Character {
    var isASCIIControl: Bool { unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) } }
}
