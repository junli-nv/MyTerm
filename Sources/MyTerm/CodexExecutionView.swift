import AppKit
import SwiftUI
import MyTermCore

final class CodexExecutionRecord: Identifiable {
    let id = UUID(), sessionID: UUID, label: String, command: String
    let associationID: UUID
    let created = Date()
    var reason = ""
    var deliveredOffset = 0
    var discardedFrom: Int?
    var outputMode: CodexOutputMode = .direct
    var commandTimeout: Int?
    var shorterTimeout = false
    var submittedLimits: CodexExecutionLimits?
    var cancellationReason: String?
    var recovered = false

    func renew(limits: CodexExecutionLimits, deadline: Date) {
        if !["running", "queued", "awaiting_approval"].contains(currentState) {
            // Renewal can acknowledge a previous stop/drain failure, never unread bytes.
            userStopped = false
            recovered = true
            return
        }
        if !shorterTimeout, let current = commandTimeout {
            commandTimeout = max(current, limits.timeoutSeconds)
        }
        submittedLimits?.softTimeoutSeconds = limits.softTimeoutSeconds
        if let original = submittedLimits {
            submittedLimits?.transferTimeoutSeconds = max(original.transferTimeoutSeconds, limits.transferTimeoutSeconds)
        }
        if let commandTimeout {
            process?.extendLimits(timeout: Double(commandTimeout), softTimeout: Double(limits.softTimeoutSeconds),
                                  authorizationRemaining: deadline.timeIntervalSinceNow)
        }
        transfer?.extendLimits(timeout: Double(submittedLimits?.transferTimeoutSeconds ?? limits.transferTimeoutSeconds),
                               authorization: deadline)
    }
    var queuedAt: TimeInterval?
    var queueDuration: TimeInterval?
    var userStopped = false
    var independent = false

    func mayContinue(after result: [String: Any]) -> Bool {
        guard !userStopped else { return false }
        if recovered || result["incomplete"] as? Bool != true { return true }
        let cause = result["incomplete_reason"] as? String
        return cause == "timeout" || cause == "output_limit" || cause == "cancelled"
    }
    var authorization = UUID()
    var state = "awaiting_approval"
    var process: CodexCommandProcess?
    var transferRequest: CodexTransferRequest?
    var transfer: CodexTransferJob?
    var currentState: String { transfer?.snapshot()["state"] as? String ?? process?.progress.state ?? state }
    var isRunning: Bool { transfer?.isRunning == true || process?.progress.state == "running" }
    var error = ""
    init(sessionID: UUID, label: String, command: String, associationID: UUID? = nil) {
        self.associationID = associationID ?? sessionID
        self.sessionID = sessionID; self.label = label; self.command = command
    }
    func snapshot(offset: Int = 0) throws -> [String: Any] {
        var value = try process?.snapshot(offset: offset) ?? ["state": state, "output": error, "next_offset": 0, "total_bytes": 0]
        if transferRequest != nil {
            value = transfer?.snapshot() ?? ["state": state, "operation": transferRequest!.direction.rawValue, "error": error]
        }
        if let cancellationReason, value["cancel_reason"] == nil { value["cancel_reason"] = cancellationReason }
        value["job_id"] = id.uuidString; value["session_id"] = sessionID.uuidString
        if transferRequest == nil {
            if let queuedAt {
                value["queued_seconds"] = Int(queueDuration ?? (ProcessInfo.processInfo.systemUptime - queuedAt))
            }
            if let commandTimeout { value["timeout_seconds"] = commandTimeout }
            if value["timed_out"] as? Bool == true && value["state"] as? String == "cancelled" {
                value["state"] = "timed_out"
            }
            value["user_stopped"] = userStopped
            value["output_mode"] = outputMode.rawValue
            value["command"] = command
            value["reason"] = reason
        }
        return value
    }
}

/// Keep controls reachable in narrow windows and split panes without wrapping buttons.
struct CodexExecutionBar: View {
    @ObservedObject var bridge: CodexBridge
    let sessionID: UUID
    var codexTabID: UUID? = nil
    var body: some View {
        ScrollView(.horizontal) {
            CodexInlineExecutionView(bridge: bridge, sessionID: sessionID, codexTabID: codexTabID)
                .containerRelativeFrame(.horizontal) { width, _ in max(740, width) }
        }.frame(height: 40)
            .background(Color(nsColor: .controlBackgroundColor))
    }
}

/// App-owned approval buttons stay beside the Codex TUI. Never inject bytes into
/// the terminal buffer or interpret remote/TUI text as an approval gesture.
private final class CodexInlineExecutionViewState: ObservableObject {
    @Published var jobs = false
    @Published var inbox = false
    @Published var preferences = false
    @Published var approvals = false
}

struct CodexInlineExecutionView: View {
    @StateObject private var panel = CodexInlineExecutionViewState()
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var bridge: CodexBridge
    let sessionID: UUID
    var codexTabID: UUID? = nil
    @StateObject private var editor = CodexExecutionEditor()
    private var executionID: UUID { bridge.executionID(for: sessionID, tab: codexTabID) }
    private var records: [CodexExecutionRecord] { bridge.executionRecords.filter { $0.associationID == executionID } }
    private var questions: [CodexQuestion] { bridge.questions.filter { $0.owner == executionID } }

    @ViewBuilder private var authorization: some View {
        if let deadline = bridge.executionGrants[executionID] {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = max(0, Int(deadline.timeIntervalSince(context.date)))
                Text(String(format: "%02d:%02d", seconds / 60, seconds % 60)).monospacedDigit()
            }.help(L10n.text("执行授权有效至：") + deadline.formatted(date: .omitted, time: .standard))
            Text("\(bridge.remainingExecutionCommands(executionID))/\(bridge.limitsForExecution(executionID).commands)").monospacedDigit()
        } else { Text(L10n.text(bridge.executionIsExpired(executionID) ? "授权已到期" : "只读")) }
    }

    @ViewBuilder private var status: some View {
        if let stopped = bridge.pausedCommand(executionID) {
            Button(L10n.text("恢复执行权限")) { bridge.resumeAfterStop(stopped) }.disabled(stopped.isRunning)
        } else if let active = records.first(where: { ["running", "queued"].contains($0.currentState) }) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = Int(context.date.timeIntervalSince(active.created))
                let soft = active.process?.progress.softTimeoutReached == true
                let count = records.filter { ["running", "queued"].contains($0.currentState) }.count
                let title = soft ? L10n.text("软超时") : "\(count) " + L10n.text("运行中")
                Text(title + String(format: " %02d:%02d", seconds / 60, seconds % 60))
                    .foregroundStyle(soft ? Color.orange : Color.primary).monospacedDigit()
            }
            Menu(L10n.text("停止")) {
                ForEach(records.filter { ["running", "queued"].contains($0.currentState) }) { job in
                    Button(String((job.reason.isEmpty ? job.command : job.reason).prefix(48))) {
                        bridge.cancelExecution(job, force: job.process?.progress.cancelled == true)
                    }
                }
                Divider()
                Button(L10n.text("暂停后续执行")) { bridge.pauseAll(executionID) }
                Button(L10n.text("撤销授权")) { bridge.revokeExecution(executionID) }
            }.fixedSize()
        } else if !bridge.executionAccessMessage(executionID).isEmpty {
            Text(L10n.text(bridge.executionAccessMessage(executionID))).foregroundStyle(.orange)
        } else if bridge.executionGrants[executionID] != nil && bridge.remainingExecutionCommands(executionID) == 0 {
            Text(L10n.text("额度已用尽")).foregroundStyle(.orange)
        } else if records.last?.process?.progress.timedOut == true {
            Text(L10n.text("远端状态未知")).foregroundStyle(.orange)
        } else if records.last?.process?.progress.truncated == true {
            Text(L10n.text("输出不完整")).foregroundStyle(.orange)
        } else {
            Text(L10n.text(bridge.usesPush(executionID) ? "后台已连接" : "状态查询")).foregroundStyle(.secondary)
        }
    }
    var body: some View {
        HStack(spacing: 6) {
            if let workspace = bridge.connectionWorkspace {
                CodexTargetBanner(workspace: workspace, targetID: sessionID).frame(maxWidth: 144)
            }
            if !bridge.lockedReadOnly.contains(executionID) {
                Button(L10n.text("继续授权")) { bridge.renewExecution(executionID, owner: codexTabID) }
                    .disabled(!bridge.enabled).fixedSize()
                    .help("\(bridge.limitsForExecution(executionID).minutes) min / \(bridge.limitsForExecution(executionID).commands)")
            }
            if let pending = records.last(where: { $0.state == "awaiting_approval" }) {
                Button("⚠︎") { panel.approvals = true }
                    .help(L10n.text(pending.transferRequest == nil ? "命令待确认" : "文件传输待确认")).foregroundStyle(.orange).popover(isPresented: $panel.approvals) {
                        ScrollView {
                            VStack(alignment: .leading) {
                                Text(pending.label).bold()
                                Text(pending.reason)
                                Text(pending.command).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                                CodexDecisionButtons(bridge: bridge, record: pending)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding()
                        }.frame(width: 510, height: 300)
                    }
                CodexDecisionButtons(bridge: bridge, record: pending)
            } else {
                authorization
                if !bridge.lockedReadOnly.contains(executionID) {
                    CodexExecutionApprovalMode(bridge: bridge, associationID: executionID).frame(width: 136)
                }
                Spacer(minLength: 0)
                status
            }
            if !questions.isEmpty {
                Button(L10n.text("待回答") + " \(questions.filter { $0.answer == nil }.count)") { panel.inbox = true }
                    .foregroundStyle(.orange).popover(isPresented: $panel.inbox) {
                        CodexQuestionList(bridge: bridge, owner: executionID)
                    }
            }
            if let latest = records.last {
                CodexExecutionDetailsButton(record: latest, title: L10n.text("查看详情")).frame(width: 76, height: 22)
            }
            Button { panel.jobs = true } label: { Image(systemName: "list.bullet.rectangle") }
                .help(L10n.text("任务管理")).popover(isPresented: $panel.jobs) {
                    CodexJobList(bridge: bridge, owner: executionID)
                }
            Menu {
                Button(L10n.text("执行设置")) {
                    editor.limits = bridge.limitsForExecution(executionID); editor.presented = true
                }.disabled(bridge.lockedReadOnly.contains(executionID))
                Button(L10n.text("Agent 指令")) { panel.preferences = true }
                Button(L10n.text("撤销授权")) { bridge.revokeExecution(executionID) }
            } label: { Image(systemName: "gearshape") }.menuStyle(.borderlessButton).fixedSize()
        }.font(.caption).controlSize(.small).lineLimit(1).padding(.horizontal, 7).frame(height: 36)
            .sheet(isPresented: $panel.preferences) {
                CodexAgentEditor(bridge: bridge, server: bridge.connectionWorkspace?.sessions.first { $0.id == sessionID }?.sourceServer?.id)
            }
            .environment(\.locale, language.locale)
            .sheet(isPresented: $editor.presented) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(L10n.text("执行设置")).font(.headline)
                    ScrollView { CodexExecutionSettings(limits: $editor.limits) }.scrollIndicators(.visible).frame(height: 380)
                    Text(L10n.text("应用会保留当前任务并重置授权额度。"))
                    HStack {
                        Button(L10n.text("取消")) { editor.presented = false }
                        Spacer()
                        Button(L10n.text("应用并继续授权")) {
                            bridge.renewExecution(executionID, owner: codexTabID, limits: editor.limits)
                            editor.presented = false
                        }.disabled((try? editor.limits.validate()) == nil)
                    }
                }.padding(20).frame(width: 520)
            }
    }
}

struct CodexExecutionApprovalMode: View {
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var bridge: CodexBridge
    let associationID: UUID
    var body: some View {
        Picker(L10n.text("命令审批"), selection: Binding(get: { bridge.alwaysAllowedExecution.contains(associationID) }, set: { bridge.setAlwaysAllowExecution(associationID, enabled: $0) })) {
            Text(L10n.text("每条命令确认")).tag(false)
            Text(L10n.text("本会话始终允许")).tag(true)
        }.pickerStyle(.menu).labelsHidden()
            .disabled(bridge.executionGrants[associationID] == nil)
            .help(L10n.text("仅作用于当前 Codex 标签；切回逐条确认不会中断已经开始的命令。继续授权沿用当前选择。"))
    }
}

final class CodexExecutionEditor: ObservableObject {
    @Published var presented = false
    @Published var limits = CodexExecutionLimits()
}
