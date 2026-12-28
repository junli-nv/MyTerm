import SwiftUI
import AppKit
import MyTermCore

struct CodexReturnToInput: View {
    let terminal: MouseTerminalView
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.35)) { _ in
            if terminal.canScroll && terminal.scrollPosition < 1 && !terminal.getTerminal().isDisplayBufferAlternate {
                Button { terminal.returnToCodexInput(); terminal.window?.makeFirstResponder(terminal) } label: {
                    Label(L10n.text("回到底部"), systemImage: "arrow.down")
                }.buttonStyle(.borderedProminent).padding(12)
            }
        }
    }
}

struct CodexDecisionButtons: View {
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var bridge: CodexBridge
    let record: CodexExecutionRecord
    var body: some View {
        HStack(spacing: 5) {
            Button(L10n.text("单次允许")) { bridge.approveExecution(record) }
            if record.transferRequest == nil {
                Button(L10n.text("始终允许")) {
                    guard record.state == "awaiting_approval" else { return }
                    bridge.setAlwaysAllowExecution(record.associationID, enabled: true)
                }
            }
            Button(L10n.text("拒绝")) { bridge.cancelExecution(record) }
        }.fixedSize().disabled(record.state != "awaiting_approval").environment(\.locale, language.locale)
    }
}

private final class CodexQuestionListState: ObservableObject {
    @Published var replies = [UUID: String]()
}

struct CodexQuestionList: View {
    @StateObject private var panel = CodexQuestionListState()
    @ObservedObject var bridge: CodexBridge
    let owner: UUID
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(bridge.questions.filter { $0.owner == owner }.reversed()) { q in
                    Text(L10n.text(q.blocking ? "等待决定" : "可继续其他任务")).font(.caption).foregroundStyle(.secondary)
                    Text(q.text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    if let answer = q.answer { Text("✓ " + answer).foregroundStyle(.green) }
                    else if !bridge.usesPush(owner) || q.failed {
                        Text(L10n.text("回答未确认，请在终端继续。")).foregroundStyle(.orange)
                    } else {
                        ForEach(q.options.indices, id: \.self) { i in
                            Button { bridge.answer(q, text: q.options[i]) } label: {
                                Text(q.options[i]).fixedSize(horizontal: false, vertical: true)
                            }.disabled(q.sending)
                        }
                        HStack {
                            TextField(L10n.text("自定义回答"), text: Binding(get: { panel.replies[q.id] ?? "" }, set: { panel.replies[q.id] = $0 }), axis: .vertical)
                            Button(L10n.text("发送")) { bridge.answer(q, text: panel.replies[q.id] ?? "") }
                                .disabled(q.sending || (panel.replies[q.id] ?? "").isEmpty)
                        }
                    }
                    Divider()
                }
            }.padding()
        }.lineLimit(nil).frame(width: 430, height: 350)
    }
}

private final class CodexJobListState: ObservableObject {
    @Published var filter = 0
    @Published var selected: UUID?
    @Published var offset = 0
}

struct CodexJobList: View {
    @StateObject private var panel = CodexJobListState()
    @ObservedObject var bridge: CodexBridge
    let owner: UUID
    private var jobs: [CodexExecutionRecord] {
        bridge.executionRecords.filter {
            let running = ["running", "queued", "awaiting_approval"].contains($0.currentState)
            return $0.associationID == owner && (panel.filter == 0 || running == (panel.filter == 1))
        }.reversed()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("任务管理")).font(.headline)
            Picker("", selection: $panel.filter) {
                Text(L10n.text("全部")).tag(0); Text(L10n.text("运行中")).tag(1); Text(L10n.text("已结束")).tag(2)
            }.pickerStyle(.segmented).onChange(of: panel.filter) { _, _ in panel.selected = nil; panel.offset = 0 }
            ScrollView {
                ForEach(jobs) { job in
                    HStack {
                        Button {
                            panel.selected = job.id; panel.offset = 0
                        } label: {
                            Text(job.reason.isEmpty ? job.command : job.reason).lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.plain)
                        Text(localizedState(job.currentState)).font(.caption.monospaced())
                        if ["running", "queued"].contains(job.currentState) {
                            let force = job.process?.progress.cancelled == true
                            Button(L10n.text(force ? "强制结束当前命令" : "停止")) { bridge.cancelExecution(job, force: force) }
                        }
                    }.padding(6).background(job.id == panel.selected ? Color.accentColor.opacity(0.15) : Color.clear)
                }
            }.frame(height: 164)
            Divider()
            if let job = jobs.first(where: { $0.id == panel.selected }) ?? jobs.first {
                details(job).id(job.id)
            } else { Text(L10n.text("暂无任务")).foregroundStyle(.secondary) }
            Spacer()
        }.lineLimit(nil).padding(16).frame(width: 560, height: 500)
    }

    private func localizedState(_ state: String) -> String {
        switch state {
        case "running": return L10n.text("运行中")
        case "queued": return L10n.text("已排队")
        case "failed": return L10n.text("执行失败")
        case "completed": return L10n.text("已完成")
        case "awaiting_approval": return L10n.text("命令待确认")
        case "cancelled": return L10n.text("已取消")
        case "timed_out": return L10n.text("已超时")
        case "rejected": return L10n.text("已拒绝")
        default: return state
        }
    }

    @ViewBuilder private func details(_ job: CodexExecutionRecord) -> some View {
        let result = (try? job.snapshot(offset: panel.offset)) ?? [:]
        let output = result["output"] as? String ?? job.error
        let next = result["next_offset"] as? Int ?? 0
        let total = result["total_bytes"] as? Int ?? 0
        HStack {
            Text(job.label).bold()
            Text(job.created, style: .time)
            if let code = result["exit_code"] as? NSNumber { Text("exit \(code)") }
            Spacer()
            if job.state == "awaiting_approval" { CodexDecisionButtons(bridge: bridge, record: job) }
        }
        if let progress = result["progress_bytes"] as? Int { Text("\(progress) / \(total) B") }
        ScrollView {
            VStack(alignment: .leading) {
                Text(job.command).foregroundStyle(.secondary)
                Divider()
                Text(output)
            }.textSelection(.enabled).font(.system(.caption, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading)
        }
        HStack {
            Button(L10n.text("复制命令")) { copy(job.command) }
            Button(L10n.text("复制本页")) { copy(output) }
            Spacer()
            Text("\(next) / \(total) B").font(.caption)
            Button("↤") { panel.offset = 0 }.disabled(panel.offset == 0)
            Button("→") { panel.offset = next }.disabled(next >= total)
        }
    }
    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
