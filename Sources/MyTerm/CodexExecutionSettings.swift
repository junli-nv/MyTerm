import SwiftUI
import MyTermCore

/// Used for saved launch defaults and an existing association's explicit renewal.
struct CodexExecutionSettings: View {
    @Binding var limits: CodexExecutionLimits
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            number("授权时长（分钟）", value: $limits.minutes, range: "1–1440")
            number("每次授权命令额度", value: $limits.commands, range: "1–10000")
            number("单条命令长度（UTF-8 字节）", value: $limits.commandBytes, range: "256–32768")
            number("执行软超时（秒）", value: $limits.softTimeoutSeconds, range: "1–3599")
            number("执行硬超时（秒）", value: $limits.timeoutSeconds, range: "1–3600")
            number("Codex 文件传输超时（秒）", value: $limits.transferTimeoutSeconds, range: "1–3600")
            number("单条输出容量（MiB）", value: $limits.outputMiB, range: "1–8")
            Picker(L10n.text("命令审批"), selection: $limits.alwaysAllow) {
                Text(L10n.text("每条命令确认")).tag(false)
                Text(L10n.text("本会话始终允许")).tag(true)
            }.pickerStyle(.segmented)
            Text(L10n.text("软超时只提醒，须早于硬超时。硬超时为 1 秒时，两项均填 1，不提醒。硬超时结束本地执行，远端进程可能仍在运行。文件传输单独计时，每次确认。"))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if (try? limits.validate()) == nil {
                Text(L10n.text("请将执行限制填写在标示范围内。")).foregroundStyle(.red)
            }
        }
    }
    private func number(_ label: String, value: Binding<Int>, range: String) -> some View {
        HStack {
            Text(L10n.text(label)).fixedSize(horizontal: false, vertical: true)
            Spacer()
            TextField(range, value: value, format: .number.grouping(.never)).frame(width: 110)
            Text(range).font(.caption).foregroundStyle(.secondary).frame(width: 90, alignment: .leading)
        }
    }
}

private final class DefaultsEditor: ObservableObject {
    @Published var confirmReset = false
    @Published var draft = CodexExecutionLimits()
}

struct SSHExecutionDefaults: View {
    @ObservedObject var bridge: CodexBridge
    @StateObject private var editor = DefaultsEditor()
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.text("SSH 执行默认设置")).font(.headline)
                Spacer()
                Button(L10n.text("恢复默认值")) { editor.confirmReset = true }
                    .alert(L10n.text("恢复 SSH 执行默认设置？"), isPresented: $editor.confirmReset) {
                        Button(L10n.text("取消"), role: .cancel) {}
                        Button(L10n.text("恢复默认值")) { editor.draft = CodexExecutionLimits() }
                    }
            }
            Text(L10n.text("有效修改自动保存，仅用于新启动的 SSH Codex 标签。现有标签和本地工作不受影响。"))
                .font(.caption).fixedSize(horizontal: false, vertical: true)
            CodexExecutionSettings(limits: $editor.draft)
        }
        .onAppear { editor.draft = bridge.launchExecutionSettings }
        .onChange(of: editor.draft) { _, value in
            if (try? value.validate()) != nil { bridge.launchExecutionSettings = value }
        }
    }
}
