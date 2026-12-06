import AppKit
import SwiftUI
import MyTermCore

/// The approved management table keeps each metadata column aligned at minimum width.
struct CodexConversationTable: View {
    let records: [CodexClusterConversation]
    let checks: [String: CodexConversationCheck]
    @Binding var selectedID: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                heading("对话名称", "name").frame(maxWidth: .infinity, alignment: .leading)
                heading("最近关联 SSH", "ssh").frame(width: 125)
                heading("最后打开", "opened").frame(width: 100)
                heading("状态", "status").frame(width: 85)
            }.frame(height: 26)
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(records) { record in
                        HStack(alignment: .center, spacing: 10) {
                            CodexCatalogButton(title: (record.id == selectedID ? "● " : "○ ") + record.title,
                                identifier: "codex.conversation." + record.id) { selectedID = record.id }
                                .frame(minWidth: 100, maxWidth: .infinity, minHeight: 30, alignment: .leading)
                            Text(record.sshBindings?.last?.name ?? L10n.text("尚未关联 SSH"))
                                .font(.caption).lineLimit(2).frame(width: 125, alignment: .leading)
                                .help(record.sshBindings?.last?.name ?? L10n.text("尚未关联 SSH"))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.lastOpened, style: .date)
                                Text(record.lastOpened, style: .time)
                            }.font(.caption).frame(width: 100, alignment: .leading)
                            Text(L10n.text(status(record.id))).font(.caption).lineLimit(2)
                                .foregroundStyle(checks[record.id] == .missing ? Color.orange : Color.secondary)
                                .frame(width: 85, alignment: .leading)
                        }.padding(.vertical, 6).contentShape(Rectangle()).onTapGesture { selectedID = record.id }
                            .background(record.id == selectedID ? Color.accentColor.opacity(0.12) : Color.clear)
                        Divider()
                    }
                    if records.isEmpty {
                        Text("暂无匹配对话，可新建或切换到全部对话。").foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true).padding(.vertical, 12)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(minHeight: 100, idealHeight: 260, maxHeight: 340).scrollIndicators(.visible)
        }
    }
    private func status(_ id: String) -> String {
        switch checks[id] {
        case .none: return "未检查"
        case .available: return "可继续"
        case .missing: return "未找到"
        case .unverified: return "无法验证"
        }
    }
    private func heading(_ text: String, _ id: String) -> some View {
        CodexColumnHeading(value: L10n.text(text), identifier: "codex.column." + id)
    }
}
private struct CodexColumnHeading: NSViewRepresentable {
    let value: String
    let identifier: String
    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(labelWithString: "")
        field.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        field.textColor = .secondaryLabelColor; field.lineBreakMode = .byTruncatingTail
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }
    func updateNSView(_ field: NSTextField, context: Context) {
        field.stringValue = value; field.identifier = .init(identifier); field.toolTip = value
    }
}
