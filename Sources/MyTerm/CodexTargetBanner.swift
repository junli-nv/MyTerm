import AppKit
import SwiftUI

/// One fixed row in every connection/command state; it never injects TUI content.
struct CodexTargetBanner: View {
    @ObservedObject private var language = LanguagePreferences.shared
    @ObservedObject var workspace: Workspace
    let targetID: UUID
    var body: some View {
        Group {
            if let target = workspace.sessions.first(where: { $0.id == targetID }) {
                CodexConnectedTarget(session: target)
            } else { CodexTargetText(value: L10n.text("当前 SSH：") + L10n.text("SSH 已断开")) }
        }.padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: 28)
            .background(Color.accentColor.opacity(0.10))
            .background(Color(nsColor: .controlBackgroundColor))
    }
}
private struct CodexConnectedTarget: View {
    @ObservedObject var session: TerminalSession
    var body: some View {
        CodexTargetText(value: L10n.text("当前 SSH：") + session.label + " · " + (session.server?.host ?? "") + " · " + L10n.text(session.isRunning ? "已连接" : "SSH 已断开"))
    }
}
private struct CodexTargetText: NSViewRepresentable {
    let value: String
    func makeNSView(context: Context) -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.identifier = .init("codex.current.ssh"); label.lineBreakMode = .byTruncatingMiddle
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        return label
    }
    func updateNSView(_ label: NSTextField, context: Context) { label.stringValue = value; label.toolTip = value; label.setAccessibilityLabel(value) }
}
