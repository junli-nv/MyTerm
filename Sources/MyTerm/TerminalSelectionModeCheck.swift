import AppKit
import SwiftTerm
import MyTermCore

/// Policy choices must change complete gestures, not just serialize a setting.
enum TerminalSelectionModeCheck {
    private final class RecordingTerminal: MouseTerminalView {
        var bytes: [UInt8] = []
        var measuredCellWidth: CGFloat = 0
        func configureGrid() {
            resize(cols: 41, rows: 10)
            let wider = getOptimalFrameSize().width
            resize(cols: 40, rows: 10)
            measuredCellWidth = wider - getOptimalFrameSize().width
        }
        override func send(source: TerminalView, data: ArraySlice<UInt8>) { bytes.append(contentsOf: data) }
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        if !condition { throw ConfigurationError.invalid("Selection modes: " + message) }
    }
    private static func click(_ view: RecordingTerminal, col: Int, row: Int = 0, counts: [Int] = [1],
                      flags: NSEvent.ModifierFlags = []) {
        for count in counts {
            view.mouseDown(with: event(view, .leftMouseDown, col: col, row: row, count: count, flags: flags))
            view.mouseUp(with: event(view, .leftMouseUp, col: col, row: row, count: count, flags: flags))
        }
    }
    private static func event(_ view: RecordingTerminal, _ type: NSEvent.EventType, col: Int, row: Int = 0,
                              count: Int = 1, flags: NSEvent.ModifierFlags = [], offsetX: CGFloat = 0) -> NSEvent {
        let cellWidth = view.measuredCellWidth
        let height = view.getOptimalFrameSize().height / CGFloat(view.getTerminal().rows)
        let point = view.convert(NSPoint(x: cellWidth * (CGFloat(col) + 0.5) + offsetX,
            y: view.frame.height - height * (CGFloat(row) + 0.5)), to: nil)
        return NSEvent.mouseEvent(with: type, location: point, modifierFlags: flags, timestamp: 0,
            windowNumber: view.window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: count, pressure: 1)!
    }

    /// Called after the settings popup's actual native action; avoids touching
    /// the clipboard while proving the selected preference reaches a terminal.
    static func verifySettingsEffect(_ preferences: MousePreferences) throws {
        let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 700, height: 400))
        view.preferences = preferences
        view.configureGrid()
        view.feed(text: "alpha-beta next")
        view.mouseDown(with: event(view, .leftMouseDown, col: 2))
        // Leave automatic copying out of this settings-window probe;
        // gesture/clipboard pairing is checked below.
        let automaticCopy = preferences.copyOnSelection
        preferences.copyOnSelection = false
        defer { preferences.copyOnSelection = automaticCopy }
        view.mouseUp(with: event(view, .leftMouseUp, col: 2))
        try require(view.selection.getSelectedText() == (preferences.textSelectionMode == .singleClickWord ? "alpha-beta" : ""),
                    "Settings popup did not change terminal selection")
    }

    static func run() throws {
        let suite = "MyTerm.SelectionModeCheck.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let preferences = MousePreferences(defaults: defaults)
        try preferredDrag(defaults: defaults)
        try require(preferences.textSelectionMode == .singleClickWord, "Upgrade/default must retain current policy")
        defaults.set("unknown-future-mode", forKey: "mouse.textSelectionMode")
        try require(MousePreferences(defaults: defaults).textSelectionMode == .singleClickWord, "Invalid saved mode must safely fall back")
        let text = "alpha-beta  next 中文"
        for mode in TerminalSelectionMode.allCases {
            preferences.textSelectionMode = mode
            try require(MousePreferences(defaults: UserDefaults(suiteName: suite)!).textSelectionMode == mode, "Mode did not survive reload")
            for alternate in [false, true] {
                let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 700, height: 400))
                view.preferences = preferences
                view.configureGrid()
                view.feed(text: (alternate ? "\u{1b}[?1049h" : "") + text)
                NSPasteboard.general.clearContents(); NSPasteboard.general.setString("sentinel", forType: .string)
                click(view, col: 2)
                try require(view.selection.getSelectedText() == (mode == .singleClickWord ? "alpha-beta" : ""), "Single-click policy differs")
                try require(NSPasteboard.general.string(forType: .string) == (mode == .singleClickWord ? "alpha-beta" : "sentinel"), "Empty legacy click changed clipboard")
                click(view, col: 2, counts: [1, 2])
                try require(view.selection.getSelectedText() == (mode == .singleClickWord ? text : "alpha-beta"), "First double-click policy differs")
                try require(NSPasteboard.general.string(forType: .string) == view.selection.getSelectedText(), "Double-click clipboard differs")
                click(view, col: 2, counts: [1, 2])
                try require(view.selection.getSelectedText() == text, "Repeated double click missed logical row")
                click(view, col: 2, counts: [3, 4])
                try require(view.selection.getSelectedText() == text, "Rapid quadruple click lost logical row")
                // A fresh character drag must not inherit row/word mode.
                for (start, end, expected) in [(2, 7, "pha-b"), (8, 3, "ha-be")] {
                    view.mouseDown(with: event(view, .leftMouseDown, col: start))
                    view.mouseDragged(with: event(view, .leftMouseDragged, col: end))
                    view.mouseUp(with: event(view, .leftMouseUp, col: end))
                    try require(view.selection.getSelectedText() == expected && NSPasteboard.general.string(forType: .string) == expected,
                                "Mode changed character drag bounds/clipboard")
                }
                click(view, col: 13)
                try require(view.selection.getSelectedText() == (mode == .singleClickWord ? "next" : ""), "Legacy single click failed to clear an existing range")
                try require(NSPasteboard.general.string(forType: .string) == (mode == .singleClickWord ? "next" : "ha-be"), "Legacy clearing click overwrote the clipboard")
                view.selection.selectNone()
                click(view, col: 2, counts: mode == .singleClickWord ? [1] : [1, 2])
                click(view, col: 15, flags: .shift)
                try require(view.selection.getSelectedText() == "alpha-beta  next", "Shift extension differs between policies")
                preferences.copyOnSelection = false
                NSPasteboard.general.clearContents(); NSPasteboard.general.setString("disabled", forType: .string)
                view.selection.selectNone()
                click(view, col: 2, counts: [1, 2]); click(view, col: 2, counts: [1, 2])
                try require(view.selection.getSelectedText() == text && NSPasteboard.general.string(forType: .string) == "disabled", "Copy toggle changed mode semantics")
                preferences.copyOnSelection = true
                for protocolMode in [1000, 1002, 1003] {
                    view.selection.selectNone(); view.bytes = []
                    view.feed(text: "\u{1b}[?\(protocolMode)h\u{1b}[?1006h")
                    click(view, col: 2, counts: [1, 2])
                    try require(!view.selection.active && !view.bytes.isEmpty, "Policy intercepted remote mouse ownership")
                    click(view, col: 2, counts: [1, 2], flags: .shift)
                    try require(view.selection.getSelectedText() == (mode == .singleClickWord ? text : "alpha-beta"), "Shift local double-click policy differs")
                    view.feed(text: "\u{1b}[?\(protocolMode)l")
                }
                view.selection.selectNone()
                let word = String(repeating: "ab", count: 45)
                view.feed(text: "\u{1b}[2J\u{1b}[H" + word + " END\r\nseparate")
                click(view, col: 5, row: 1, counts: mode == .singleClickWord ? [1] : [1, 2])
                try require(view.selection.getSelectedText() == word && NSPasteboard.general.string(forType: .string) == word, "Mode split wrapped token")
                click(view, col: 5, row: 1, counts: [1, 2])
                try require(view.selection.getSelectedText() == word + " END", "Mode split logical row or crossed hard break")
                // Toggle on the same existing terminal with a word selected.
                preferences.textSelectionMode = .singleClickWord
                click(view, col: 5, row: 1)
                preferences.textSelectionMode = .doubleClickWord
                click(view, col: 5, row: 1, counts: [1, 2])
                try require(view.selection.getSelectedText() == word, "Switching modes incorrectly armed legacy row expansion")
                click(view, col: 5, row: 1, counts: [1, 2])
                try require(view.selection.getSelectedText() == word + " END", "Legacy progression lost after live switch")
                preferences.textSelectionMode = mode
            }
        }
        print("PASS: selection policies: defaults/fallback/reload, live switches, single/double/repeat/quad, drag bounds and clipboard, Shift, copy toggle, remote mouse protocols and wrapped tokens/rows")
    }

    private static func preferredDrag(defaults: UserDefaults) throws {
        let key = "mouse.preferLocalDragSelection"
        let clipboard = NSPasteboard.general
        for alternate in [false, true] {
            for protocolMode in [1000, 1002, 1003] {
                defaults.removeObject(forKey: key)
                let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 700, height: 400))
                let preferences = MousePreferences(defaults: defaults)
                view.preferences = preferences
                try require(!preferences.preferLocalDragSelection, "Missing preference must default to off")
                // Built-in Codex uses this scrolling policy in its terminal view.
                view.usesApplicationScrolling = alternate
                view.configureGrid()
                view.feed(text: (alternate ? "\u{1b}[?1049h" : "") + "alpha-beta next\u{1b}[?\(protocolMode)h\u{1b}[?1006h")
                func drag(from start: Int, to end: Int, flags: NSEvent.ModifierFlags = []) {
                    view.mouseDown(with: event(view, .leftMouseDown, col: start, flags: flags))
                    view.mouseDragged(with: event(view, .leftMouseDragged, col: end, flags: flags))
                    view.mouseUp(with: event(view, .leftMouseUp, col: end, flags: flags))
                }
                clipboard.clearContents()
                clipboard.setString("sentinel", forType: .string)
                drag(from: 2, to: 7)
                try require(!view.selection.active && !view.bytes.isEmpty && clipboard.string(forType: .string) == "sentinel",
                            "Default drag must stay with the application")
                view.bytes = []
                click(view, col: 2)
                let clickBytes = view.bytes
                try require(!clickBytes.isEmpty, "Application click must emit reports")
                let wheel = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 1, wheel2: 0, wheel3: 0)!
                let point = event(view, .leftMouseDown, col: 3, row: 1).locationInWindow
                wheel.location = point
                let wheelEvent = NSEvent(cgEvent: wheel)!
                view.bytes = []
                view.scrollWheel(with: wheelEvent)
                let wheelBytes = view.bytes
                try require(!wheelBytes.isEmpty, "Application scrolling must emit reports")

                preferences.preferLocalDragSelection = true
                try require(MousePreferences(defaults: defaults).preferLocalDragSelection, "Enabled preference must survive reload")
                view.bytes = []
                drag(from: 2, to: 7)
                try require(view.selection.getSelectedText() == "pha-b" && clipboard.string(forType: .string) == "pha-b" && view.bytes.isEmpty,
                            "Preferred drag must select exact characters and copy without any application input")
                view.mouseDown(with: event(view, .leftMouseDown, col: 2))
                try require(view.bytes.isEmpty, "Preferred policy cannot deliver the press before classifying it")
                view.mouseDragged(with: event(view, .leftMouseDragged, col: 2, offsetX: 1))
                view.mouseUp(with: event(view, .leftMouseUp, col: 2))
                try require(view.bytes == clickBytes && clipboard.string(forType: .string) == "pha-b",
                            "Preferred drag must preserve application click reports without copying a stale range")
                view.bytes = []
                view.scrollWheel(with: wheelEvent)
                try require(view.bytes == wheelBytes, "Preferred drag must preserve application wheel reports")
                view.bytes = []
                view.preferences.copyOnSelection = false
                drag(from: 8, to: 3)
                try require(view.selection.getSelectedText() == "ha-be" && clipboard.string(forType: .string) == "pha-b" && view.bytes.isEmpty,
                            "Reverse preferred drag must obey the automatic-copy switch")
                view.preferences.copyOnSelection = true
                view.selection.selectNone()
                drag(from: 2, to: 7, flags: .shift)
                try require(view.selection.getSelectedText() == "pha-b" && clipboard.string(forType: .string) == "pha-b" && view.bytes.isEmpty,
                            "Shift drag must continue selecting locally")
                view.mouseDown(with: event(view, .leftMouseDown, col: 2))
                view.feed(text: alternate ? "\u{1b}[?1049l" : "\u{1b}[?1049h")
                view.mouseDragged(with: event(view, .leftMouseDragged, col: 7))
                view.mouseUp(with: event(view, .leftMouseUp, col: 7))
                try require(!view.selection.active && clipboard.string(forType: .string) == "pha-b" && view.bytes.isEmpty,
                            "Switching screen buffers must cancel a pending drag without reporting a partial click")
            }
        }
        print("PASS: preferred drag: default and opt-in, exact selection and clipboard, application click and wheel reports, Shift and Codex scrolling policy")
    }
}
