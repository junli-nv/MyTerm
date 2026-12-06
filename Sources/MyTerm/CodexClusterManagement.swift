import AppKit
import SwiftUI

/// Storage settings affect future conversations; organization never relocates cwd.
struct CodexClusterManagement: View {
    @ObservedObject var clusters: CodexClusterModel
    @ObservedObject var selection: CodexChooserState
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("新对话存储目录").font(.caption.bold())
            Text(clusters.projectsDirectory.path).textSelection(.enabled).font(.caption).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("选择目录…") { chooseDirectory() }
                Button("恢复默认目录") { clusters.setProjectsDirectory(nil) }.disabled(clusters.catalog.projectsDirectory == nil)
            }
            Text("更改仅影响新对话；已有对话保留原工作目录，不移动文件或修改 Codex 历史。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let record = clusters.catalog.conversations.first(where: { $0.id == (selection.managing ? selection.managementID : selection.conversationID) }) {
                Text("当前对话目录").font(.caption.bold())
                Text(clusters.directory(for: record).path).textSelection(.enabled).font(.caption).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func chooseDirectory() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false
        panel.allowsMultipleSelection = false; panel.canCreateDirectories = true; panel.directoryURL = clusters.projectsDirectory
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window) { response in if response == .OK, let url = panel.url { clusters.setProjectsDirectory(url) } }
        } else if panel.runModal() == .OK, let url = panel.url { clusters.setProjectsDirectory(url) }
    }
}
