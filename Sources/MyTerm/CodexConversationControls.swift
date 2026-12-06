import AppKit
import SwiftUI

/// Native actions provide stable keyboard/accessibility targets and real action checks.
struct CodexCatalogButton: NSViewRepresentable {
    static func preferredWidth(_ title: String) -> CGFloat {
        max(100, ceil((title as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: NSFont.systemFontSize)]).width) + 36)
    }
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let identifier: String
    var enabled = true
    let action: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(title: "", target: context.coordinator, action: #selector(Coordinator.press))
        button.bezelStyle = .rounded; button.controlSize = .small
        button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        button.cell?.lineBreakMode = .byTruncatingTail
        return button
    }
    func updateNSView(_ button: NSButton, context: Context) {
        if identifier.hasPrefix("codex.conversation.") { button.isBordered = false; button.alignment = .left }
        button.title = title; button.identifier = .init(identifier); button.isEnabled = enabled && isEnabled
        button.setAccessibilityLabel(title); button.toolTip = title; context.coordinator.action = action
    }
    final class Coordinator: NSObject {
        var action: (() -> Void)?
        @objc func press() { action?() }
    }
}
