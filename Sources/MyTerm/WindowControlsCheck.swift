import AppKit
import MyTermCore

/// Real mouse routing and layout checks, compiled identically into Debug and Release.
/// Requires --smoke-test so settings/history are never persisted.
final class WindowControlsCheck {
    private let window: NSWindow
    private let workspace: Workspace
    private var phase = 0
    private var checkedTabDrag = false
    private var timer: Timer?
    private var baseline = NSRect.zero
    private var originalWindow = NSRect.zero
    private var tabAreaBeforeSwitch = NSRect.zero
    private var fixture: TerminalSession!
    private var local: TerminalSession!
    private var deadline = Date().addingTimeInterval(30)

    private init(window: NSWindow, workspace: Workspace) { self.window = window; self.workspace = workspace }
    static func run(window: NSWindow, workspace: Workspace) {
        let check = WindowControlsCheck(window: window, workspace: workspace)
        do {
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--terminal-focus-only") {
                try TerminalContainerFocusCheck.run()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--codex-bridge-only") {
                try CodexBridgeCheck.run()
                try CodexConversationChooserCheck.run()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"),
               let index = ProcessInfo.processInfo.arguments.firstIndex(of: "--codex-display-fixture"), ProcessInfo.processInfo.arguments.indices.contains(index + 1) {
                try CodexDisplayCheck.capturedCLI(path: ProcessInfo.processInfo.arguments[index + 1])
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--codex-geometry-only") {
                try CodexDisplayCheck.geometry()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--codex-frame-only") {
                try CodexDisplayCheck.synchronizedFrames()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--codex-conversations-only") {
                try CodexConversationChooserCheck.run()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--tab-context-only") {
                workspace.newLocal()
                RunLoop.main.run(until: Date().addingTimeInterval(0.15))
                for _ in 0..<(ProcessInfo.processInfo.arguments.contains("--tab-context-stress") ? 3 : 1) {
                    try SessionTabDragCheck.run(workspace: workspace)
                    try SessionTabContextMenuCheck.run(window: window, workspace: workspace)
                }
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--terminal-copy-only") {
                try TerminalCopyCheck.run()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            if ProcessInfo.processInfo.arguments.contains("--smoke-test"), ProcessInfo.processInfo.arguments.contains("--codex-replay-only") {
                try CodexReplayCheck.run()
                workspace.stopAll(); NSApp.terminate(nil)
                return
            }
            try MouseInteractionCheck.run(window: window)
            try AppearanceHistoryCheck.run()
            try GroupNameDialogCheck.run()
            try SystemMenuLocalizationCheck.run()
            try FontZoomKeyboardCheck.run()
            try FullscreenScrollCheck.run()
            try TmuxPrefixInputCheck.run()
            try KeyboardRepeatCheck.run()
            try TerminalInputStateCheck.run()
            try TerminalContainerFocusCheck.run()
            try TerminalPasteCheck.run()
            try TerminalScrollCheck.run()
            try CodexReplayCheck.run()
            try CodexDisplayCheck.geometry()
            try CodexDisplayCheck.synchronizedFrames()
            try TerminalSearchCheck.run()
            try TabAppearanceCheck.run()
            try TerminalDiagnosticsCheck.run(workspace: workspace)
            try TerminalCopyCheck.run()
            try SSHDisconnectCheck.run()
            try SSHForwardCheck.run()
            try OutputHighlightCheck.run()
            try ThemeColorCheck.run()
            ThemeLayoutCheck.run()
            try SettingsTabsCheck.run()
            try ServerEditorLayoutCheck.run()
            try SSHConfigurationAuditCheck.run()
            try JumpManagerCheck.run()
            check.require(!window.isOpaque && window.backgroundColor == .clear, "Window must composite terminal background opacity")
            window.makeKeyAndOrderFront(nil)
            check.local = workspace.selected!
            let server = Server(host: "localhost")
            let context = try SSHLaunchContext(server: server)
            check.fixture = TerminalSession(label: "SFTP panel fixture", executable: "/bin/bash", arguments: ["--noprofile", "--norc", "-i"], server: server, context: context, directory: "/tmp")
            workspace.sessions.append(check.fixture)
            workspace.selectedID = check.fixture.id
            // Earlier suites have their own bounded waits; start this phase budget now.
            check.deadline = Date().addingTimeInterval(30)
            check.timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in check.tick() }
        } catch { check.fail(error.localizedDescription) }
    }
    private func fail(_ message: String) -> Never {
        workspace.stopAll()
        fputs("FAIL: window controls phase \(phase): \(message)\n", stderr)
        exit(1)
    }
    private func require(_ condition: Bool, _ message: String) { if !condition { fail(message) } }
    private func descendants(_ root: NSView) -> [NSView] { [root] + root.subviews.flatMap { descendants($0) } }
    private func button(_ id: String) -> NSButton {
        guard let result = descendants(window.contentView!).compactMap({ $0 as? NSButton }).first(where: { $0.identifier?.rawValue == id }) else { fail("Missing \(id)") }
        require(result.bounds.width >= 28 && result.bounds.height >= 28, "Button target is too small")
        return result
    }
    private func click(_ point: NSPoint, count: Int = 1) {
        let now = ProcessInfo.processInfo.systemUptime
        let down = NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: now, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: count, pressure: 1)!
        let up = NSEvent.mouseEvent(with: .leftMouseUp, location: point, modifierFlags: [], timestamp: now + 0.01, windowNumber: window.windowNumber, context: nil, eventNumber: 2, clickCount: count, pressure: 0)!
        // Native button tracking consumes its mouse-up in the event loop.
        NSApp.postEvent(up, atStart: true)
        window.sendEvent(down)
    }
    private func clickButton(_ id: String, edge: Bool = false) {
        let control = button(id)
        let localPoint = NSPoint(x: edge ? 2 : control.bounds.midX, y: control.bounds.midY)
        click(control.convert(localPoint, to: nil))
    }
    private func doubleClickBlank() {
        guard let area = descendants(window.contentView!).first(where: { $0 is TabBarDragView }) else { fail("Missing blank drag area") }
        require(area.bounds.width > 80, "Blank area must fill available tab strip")
        let point = area.convert(NSPoint(x: area.bounds.midX, y: area.bounds.midY), to: nil)
        click(point)
        click(point, count: 2)
    }
    private func checkTitleSeparator() {
        guard let content = window.contentView,
              let bitmap = content.bitmapImageRepForCachingDisplay(in: content.bounds) else {
            fail("Cannot capture title separator")
        }
        content.cacheDisplay(in: content.bounds, to: bitmap)
        let scaleX = CGFloat(bitmap.pixelsWide) / content.bounds.width
        let scaleY = CGFloat(bitmap.pixelsHigh) / content.bounds.height
        // The line is the final physical pixel INSIDE the 30-point strip.
        // Also check the adjacent native view's geometry: opacity on one row alone
        // misses gaps introduced by fractional SwiftUI/AppKit layout rounding.
        let row = Int(30 * scaleY) - 1
        require(window.titlebarSeparatorStyle == .none, "System title separator duplicates custom line")
        guard let terminal = workspace.selected?.terminal.enclosingScrollView else { fail("Missing selected terminal") }
        let frame = terminal.convert(terminal.bounds, to: content)
        let terminalTop = content.isFlipped ? frame.minY : content.bounds.height - frame.maxY
        require(abs(terminalTop - 30) < 0.01, "Transparent gap between title strip and terminal: \(terminalTop) pt")
        for fraction in [0.25, 0.5, 0.75] {
            let column = Int(content.bounds.width * fraction * scaleX)
            require((bitmap.colorAt(x: column, y: row)?.alphaComponent ?? 0) > 0.98,
                    "Title separator exposes the transparent window backing")
        }
    }
    private func terminalFrame() -> NSRect {
        guard let scroll = fixture.terminal.enclosingScrollView else { fail("No terminal scroll view") }
        return scroll.convert(scroll.bounds, to: nil)
    }
    private func tick() {
        if Date() > deadline { fail("Timed out") }
        window.contentView?.layoutSubtreeIfNeeded()
        switch phase {
        case 0:
            // Run provider checks from the timer, outside the main dispatch callback:
            // a nested run loop cannot drain that queue while its caller is executing.
            if !checkedTabDrag {
                checkedTabDrag = true
                do {
                    try SessionTabDragCheck.run(workspace: workspace)
                    try SessionTabContextMenuCheck.run(window: window, workspace: workspace)
                    try SessionTabRenameCheck.run(window: window, workspace: workspace)
                    try TerminalSearchCheck.shortcuts(window: window, workspace: workspace)
                    try ServerTreeCheck.run()
                    try SFTPInteractionCheck.run()
                    try SplitPaneCheck.run()
                    try PaneBroadcastCheck.run()
                    try AppUpdateCheck.run()
                    try SplitPaneCheck.shortcuts(window: window, workspace: workspace)
                }
                catch { fail(error.localizedDescription) }
                deadline = Date().addingTimeInterval(30) // Provider suites have their own bounded waits.
                return // Let SwiftUI restore the selected terminal before inspecting geometry.
            }
            guard fixture.isRunning, fixture.terminal.window != nil else { return }
            require(!fixture.statusBarVisible && !fixture.showSFTP && !workspace.sidebarVisible, "Panels must start hidden")
            baseline = terminalFrame()
            require(window.frame.height - baseline.maxY <= 34, "Title strip regressed to two rows")
            checkTitleSeparator()
            clickButton("tabbar.status", edge: true)
        case 1:
            require(fixture.statusBarVisible, "Bottom bar did not open")
            require(terminalFrame().height < baseline.height - 10, "Bottom bar state changed but layout did not")
            clickButton("tabbar.status")
        case 2:
            require(!fixture.statusBarVisible && abs(terminalFrame().height - baseline.height) < 2, "Bottom bar did not close")
            clickButton("tabbar.sftp", edge: true)
        case 3:
            require(fixture.showSFTP && terminalFrame().width < baseline.width - 150, "SFTP panel did not open")
            checkTitleSeparator()
            do { try SFTPResizeCheck.run(window: window, terminal: fixture.terminal) }
            catch { fail(error.localizedDescription) }
            clickButton("tabbar.sftp")
        case 4:
            require(!fixture.showSFTP && abs(terminalFrame().width - baseline.width) < 2, "SFTP panel did not close")
            clickButton("tabbar.sidebar", edge: true)
        case 5:
            require(workspace.sidebarVisible && terminalFrame().width < baseline.width - 150, "Sidebar did not open")
            checkTitleSeparator()
            clickButton("tabbar.sidebar")
        case 6:
            require(!workspace.sidebarVisible && abs(terminalFrame().width - baseline.width) < 2, "Sidebar did not close")
            originalWindow = window.frame
            doubleClickBlank()
        case 7:
            require(window.frame != originalWindow && window.isZoomed, "Double-click did not maximize")
            doubleClickBlank()
        case 8:
            require(abs(window.frame.width - originalWindow.width) < 2 && abs(window.frame.height - originalWindow.height) < 2, "Double-click did not restore")
            guard let area = descendants(window.contentView!).first(where: { $0 is TabBarDragView }) else { fail("No tab drag area") }
            tabAreaBeforeSwitch = area.convert(area.bounds, to: nil)
            let sftp = button("tabbar.sftp")
            require(sftp.convert(sftp.bounds, to: nil).minX > window.contentView!.bounds.width - 90, "SFTP toggle must sit beside the right-hand plus button")
            workspace.selectedID = local.id
        case 9:
            guard let area = descendants(window.contentView!).first(where: { $0 is TabBarDragView }) else { fail("No tab drag area") }
            let after = area.convert(area.bounds, to: nil)
            require(abs(after.minX - tabAreaBeforeSwitch.minX) < 1 && abs(after.width - tabAreaBeforeSwitch.width) < 1, "Switching SSH/local shifted the tab strip")
            checkTitleSeparator()
            require(!descendants(window.contentView!).contains(where: { $0.identifier?.rawValue == "tabbar.sftp" }), "Local shell must not expose SFTP control")
            clickButton("tabbar.status")
        case 10:
            require(local.statusBarVisible && !fixture.statusBarVisible, "Tab switch button changed wrong session")
            workspace.selectedID = fixture.id
        case 11:
            clickButton("tabbar.status")
        case 12:
            require(fixture.statusBarVisible && local.statusBarVisible, "Session button lost its target after switching back")
            print("PASS: window controls: actual mouse clicks, padded targets, bottom bar, sidebar, SFTP panel, double-click maximize/restore, per-tab state and stable SSH/local tab geometry")
            timer?.invalidate(); timer = nil
            workspace.stopAll()
            NSApp.terminate(nil)
            return
        default: fail("Unknown phase")
        }
        phase += 1
    }
}
