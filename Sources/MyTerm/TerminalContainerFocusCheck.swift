import AppKit
import MyTermCore

/// Reusing an already mounted terminal must reacquire focus after AppKit detaches it.
enum TerminalContainerFocusCheck {
    static func run() throws {
        func require(_ value: Bool, _ message: String) throws { if !value { throw ConfigurationError.invalid("Terminal reattachment: " + message) } }
        let session = TerminalSession(label: "Focus remount fixture", executable: "/bin/cat", arguments: [])
        defer { session.stop() }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 500), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 800, height: 500))
        let container = TerminalContainer(session: session)
        container.frame = root.bounds; root.addSubview(container); window.contentView = root
        NSApp.activate(ignoringOtherApps: true); window.makeKeyAndOrderFront(nil)
        defer { window.close() }
        func settle() { root.layoutSubtreeIfNeeded(); RunLoop.main.run(until: Date().addingTimeInterval(0.3)); root.layoutSubtreeIfNeeded() }
        settle()
        try require(window.firstResponder === session.terminal, "Initial mount did not focus terminal")
        for _ in 0..<3 {
            container.removeFromSuperview(); settle()
            try require(window.firstResponder !== session.terminal, "Detached terminal kept window focus")
            root.addSubview(container); container.needsLayout = true; settle()
            try require(window.firstResponder === session.terminal, "Reattached active terminal left focus on the window")
        }
        let field = NSTextField(string: "Editor focus fixture")
        field.frame = NSRect(x: 0, y: 0, width: 200, height: 24); root.addSubview(field)
        window.makeFirstResponder(field)
        let editor = window.firstResponder
        container.removeFromSuperview(); root.addSubview(container); container.needsLayout = true; settle()
        try require(window.firstResponder === editor, "Remount stole focus from an existing editor")
        let other = MouseTerminalView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        root.addSubview(other); window.makeFirstResponder(other)
        container.configure(session, isFocused: false)
        container.removeFromSuperview(); root.addSubview(container); container.needsLayout = true; settle()
        try require(window.firstResponder === other, "Inactive remounted pane stole keyboard focus")
        print("PASS: active terminal reattachment restores keyboard focus; existing editor and inactive-pane responders are preserved")
    }
}
