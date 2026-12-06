import AppKit
import SwiftUI
import MyTermCore

/// User-opened details do not change the terminal grid or open automatically.
struct CodexExecutionDetailsButton: NSViewRepresentable {
    let record: CodexExecutionRecord
    // Cross the representable boundary as a value so a locale-only change
    // cannot be discarded as an unchanged native control.
    let title: String
    func makeCoordinator() -> Coordinator { Coordinator(record: record) }
    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(title: "", target: context.coordinator, action: #selector(Coordinator.showDetails(_:)))
        button.bezelStyle = .rounded; button.controlSize = .small
        button.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        button.identifier = NSUserInterfaceItemIdentifier("codex.execution.details")
        return button
    }
    func updateNSView(_ button: NSButton, context: Context) {
        if context.coordinator.record.id != record.id { context.coordinator.popover?.close() }
        context.coordinator.record = record
        button.title = title; button.setAccessibilityLabel(title)
    }
    final class Coordinator: NSObject {
        var record: CodexExecutionRecord
        var popover: NSPopover?
        init(record: CodexExecutionRecord) { self.record = record }
        @objc func showDetails(_ sender: NSButton) {
            if popover?.isShown == true { popover?.close(); return }
            let controller = NSViewController()
            controller.view = NSView(frame: NSRect(x: 0, y: 0, width: 580, height: 280))
            func scrollableText(_ value: String, identifier: String, frame: NSRect) -> NSScrollView {
                let scroll = NSScrollView(frame: frame)
                scroll.hasVerticalScroller = true; scroll.autohidesScrollers = false
                scroll.borderType = .bezelBorder
                let text = NSTextView(frame: scroll.contentView.bounds)
                text.identifier = NSUserInterfaceItemIdentifier(identifier)
                text.isEditable = false; text.isSelectable = true; text.isRichText = false
                text.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
                text.isVerticallyResizable = true; text.isHorizontallyResizable = false
                text.minSize = NSSize(width: 0, height: scroll.contentSize.height)
                text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
                text.textContainer?.widthTracksTextView = true
                text.autoresizingMask = [.width]
                scroll.documentView = text
                text.string = value; text.sizeToFit()
                return scroll
            }
            controller.view.addSubview(scrollableText(record.label + "\n" + record.reason, identifier: "codex.execution.reason",
                frame: NSRect(x: 12, y: 216, width: 556, height: 52)))
            controller.view.addSubview(scrollableText(record.command, identifier: "codex.execution.command-script",
                frame: NSRect(x: 12, y: 12, width: 556, height: 196)))
            let panel = NSPopover(); panel.behavior = .transient; panel.animates = false
            panel.contentViewController = controller; panel.contentSize = controller.view.bounds.size
            popover = panel
            panel.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
        }
        deinit { popover?.close() }
    }
}
