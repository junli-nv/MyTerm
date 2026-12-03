import AppKit
import SwiftUI

enum TerminalSelectionMode: String, CaseIterable {
    case singleClickWord, doubleClickWord

    var title: String {
        switch self {
        case .singleClickWord: return "单击选词"
        case .doubleClickWord: return "双击选词"
        }
    }
    var detail: String {
        switch self {
        case .singleClickWord: return "单击松开选中整个词或字符串，双击直接选中完整逻辑行（包括折行部分）。"
        case .doubleClickWord: return "单击不选词并清除原选区；首次双击选词，在同一词上再次双击选中完整逻辑行（包括折行部分）。"
        }
    }
}

/// Short labels keep the popup compact; the form supplies the full gesture rules.
struct TerminalSelectionModePicker: NSViewRepresentable {
    @Binding var selection: TerminalSelectionMode

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection) }
    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton()
        button.identifier = NSUserInterfaceItemIdentifier("terminal.selectionMode")
        button.target = context.coordinator
        button.action = #selector(Coordinator.changed(_:))
        return button
    }
    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.selection = $selection
        let titles = TerminalSelectionMode.allCases.map { L10n.text($0.title) }
        if button.itemTitles != titles { button.removeAllItems(); button.addItems(withTitles: titles) }
        button.selectItem(at: TerminalSelectionMode.allCases.firstIndex(of: selection)!)
        button.setAccessibilityLabel(L10n.text("文本选择方式"))
        button.toolTip = L10n.text(selection.detail)
    }
    final class Coordinator: NSObject {
        var selection: Binding<TerminalSelectionMode>
        init(selection: Binding<TerminalSelectionMode>) { self.selection = selection }
        @objc func changed(_ sender: NSPopUpButton) {
            guard TerminalSelectionMode.allCases.indices.contains(sender.indexOfSelectedItem) else { return }
            selection.wrappedValue = TerminalSelectionMode.allCases[sender.indexOfSelectedItem]
        }
    }
}
