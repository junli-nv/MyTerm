import AppKit
import SwiftTerm
import MyTermCore

/// Complete press/motion/release sequences: single-click tokens coexist with
/// double-click logical rows, character drags and remote mouse ownership.
enum TerminalSingleClickCheck {
    private final class RecordingTerminal: MouseTerminalView {
        var bytes: [UInt8] = []
        var links: [String] = []
        override func send(source: TerminalView, data: ArraySlice<UInt8>) { bytes.append(contentsOf: data) }
        override func requestOpenLink(source: TerminalView, link: String, params: [String: String]) { links.append(link) }
    }
    static func run() throws {
        func require(_ value: Bool, _ message: String) throws {
            if !value { throw ConfigurationError.invalid("Single-click selection: " + message) }
        }
        let suite = "MyTerm.SingleClickCheck.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let preferences = MousePreferences(defaults: defaults)
        let text = "alpha-beta  next 中文"
        for alternate in [false, true] {
            let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 700, height: 400))
            view.preferences = preferences
            view.resize(cols: 41, rows: 10)
            let width41 = view.getOptimalFrameSize().width
            view.resize(cols: 40, rows: 10)
            // Subtract two optimal grid sizes so reserved scrollbar space does
            // not distort the input cell coordinates.
            let cellWidth = width41 - view.getOptimalFrameSize().width
            let cellHeight = view.getOptimalFrameSize().height / 10
            func event(_ type: NSEvent.EventType, col: Int, row: Int = 0, count: Int = 1,
                       flags: NSEvent.ModifierFlags = []) -> NSEvent {
                let point = view.convert(NSPoint(x: cellWidth * (CGFloat(col) + 0.5),
                    y: view.frame.height - cellHeight * (CGFloat(row) + 0.5)), to: nil)
                return NSEvent.mouseEvent(with: type, location: point, modifierFlags: flags, timestamp: 0,
                    windowNumber: view.window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: count, pressure: 1)!
            }
            func click(_ col: Int, row: Int = 0, counts: [Int] = [1], flags: NSEvent.ModifierFlags = []) {
                for count in counts {
                    view.mouseDown(with: event(.leftMouseDown, col: col, row: row, count: count, flags: flags))
                    view.mouseUp(with: event(.leftMouseUp, col: col, row: row, count: count, flags: flags))
                }
            }
            func drag(_ start: Int, _ end: Int, endRow: Int = 0, expected: String) throws {
                view.mouseDown(with: event(.leftMouseDown, col: start))
                view.mouseDragged(with: event(.leftMouseDragged, col: end, row: endRow))
                try require(view.selection.getSelectedText() == expected, "First motion lost the press anchor or retained word/row mode")
                view.mouseUp(with: event(.leftMouseUp, col: end, row: endRow))
                try require(view.selection.getSelectedText() == expected, "Mouse release replaced a character drag with a token")
                try require(NSPasteboard.general.string(forType: .string) == expected, "Drag clipboard differs from character range")
            }
            view.feed(text: (alternate ? "\u{1b}[?1049h" : "") + "\u{1b}[2J\u{1b}[H" + text)
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString("clipboard sentinel", forType: .string)
            view.mouseDown(with: event(.leftMouseDown, col: 2))
            try require(NSPasteboard.general.string(forType: .string) == "clipboard sentinel", "Copied before release")
            view.mouseUp(with: event(.leftMouseUp, col: 2))
            try require(view.selection.getSelectedText() == "alpha-beta", "Single click must select the whole whitespace token")
            try require(NSPasteboard.general.string(forType: .string) == "alpha-beta", "Single-click automatic copy failed")
            click(2, counts: [1, 2])
            try require(view.selection.getSelectedText() == text, "First double click must select the complete logical row")
            try require(NSPasteboard.general.string(forType: .string) == text, "Double-click logical-row clipboard differs")
            click(2, counts: [1, 2])
            try require(view.selection.getSelectedText() == text, "Repeated double click changed logical-row selection")
            click(2, counts: [3, 4])
            try require(view.selection.getSelectedText() == text, "Rapid quadruple click changed logical-row selection")
            view.selection.selectNone()
            click(13, counts: [1, 2])
            try require(view.selection.getSelectedText() == text, "Fresh double click depended on a prior token selection")
            try require(NSPasteboard.general.string(forType: .string) == text, "Fresh double-click clipboard differs")
            try drag(2, 7, expected: "pha-b")
            try drag(8, 3, expected: "ha-be")
            click(13)
            try require(view.selection.getSelectedText() == "next", "Single click after a drag did not restart token selection")
            click(2)
            click(15, flags: .shift)
            try require(view.selection.getSelectedText() == "alpha-beta  next", "Shift click replaced rather than extended an existing range")
            preferences.copyOnSelection = false
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString("copy disabled", forType: .string)
            click(13)
            try require(view.selection.getSelectedText() == "next", "Disabled auto-copy disabled selection")
            try require(NSPasteboard.general.string(forType: .string) == "copy disabled", "Disabled auto-copy changed clipboard")
            click(13, counts: [1, 2])
            try require(view.selection.getSelectedText() == text, "Disabled auto-copy disabled logical-row selection")
            try require(NSPasteboard.general.string(forType: .string) == "copy disabled", "Disabled double-click auto-copy changed clipboard")
            preferences.copyOnSelection = true
            view.bytes = []
            for mode in [1000, 1002, 1003] {
                view.selection.selectNone()
                view.feed(text: "\u{1b}[?\(mode)h\u{1b}[?1006h")
                click(2)
                try require(!view.selection.active && !view.bytes.isEmpty, "Intercepted remote mouse owner")
                click(2, flags: .shift)
                try require(view.selection.getSelectedText() == "alpha-beta", "Shift single click failed to select locally")
                try require(NSPasteboard.general.string(forType: .string) == "alpha-beta", "Shift clipboard differs")
                click(2, counts: [1, 2], flags: .shift)
                try require(view.selection.getSelectedText() == text, "Shift double click failed to select a logical row locally")
                try require(NSPasteboard.general.string(forType: .string) == text, "Shift logical-row clipboard differs")
                view.feed(text: "\u{1b}[?\(mode)l")
                view.bytes = []
            }
            view.selection.selectNone()
            view.feed(text: "\u{1b}[2J\u{1b}[Hhttps://example.invalid/path")
            click(5)
            try require(view.selection.getSelectedText() == "https://example.invalid/path" && view.links.isEmpty, "Plain URL click opened rather than selected text")
            click(5, flags: .command)
            try require(view.links == ["https://example.invalid/path"], "Command-click URL route changed")
            view.feed(text: "\u{1b}[2J\u{1b}[H" + text + "\r\nsuffix")
            try drag(6, 3, endRow: 1, expected: "beta  next 中文\nsuf")
            let wrapped = String(repeating: "ab", count: 45)
            view.feed(text: "\u{1b}[2J\u{1b}[H" + wrapped + " END")
            click(5, row: 1)
            try require(view.selection.getSelectedText() == wrapped, "Single click split a wrapped token")
            try require(NSPasteboard.general.string(forType: .string) == wrapped, "Wrapped single-click clipboard differs")
            click(5, row: 1, counts: [1, 2])
            try require(view.selection.getSelectedText() == wrapped + " END", "First double click split a wrapped logical row")
            try require(NSPasteboard.general.string(forType: .string) == wrapped + " END", "Wrapped double-click clipboard differs")
            try drag(38, 4, endRow: 1, expected: "ababab")
            view.feed(text: "\u{1b}[2J\u{1b}[Hleft\t右侧")
            click(9)
            try require(view.selection.getSelectedText() == "右侧", "Single click split a wide cell or crossed a tab delimiter")
            try require(view.bytes.isEmpty, "Local selection sent terminal input")
        }
        print("PASS: single-click tokens and clipboard; first-double logical rows and repeat/quad stability; press-anchored forward/reverse character drags; Shift, copy toggle, remote mouse ownership and Command links")
    }
}
