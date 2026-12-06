import AppKit
import SwiftUI
import SwiftTerm
import MetalKit
import MyTermCore

enum CodexDisplayCheck {
    private final class RecordingTerminal: MouseTerminalView {
        var draws = 0
        var sent: [UInt8] = []
        override func draw(_ rect: NSRect) { draws += 1; super.draw(rect) }
        override func send(source: SwiftTerm.TerminalView, data: ArraySlice<UInt8>) { sent.append(contentsOf: data) }
    }
    static func geometry() throws {
        func require(_ value: Bool, _ message: String) throws {
            if !value { throw ConfigurationError.invalid("Codex display geometry: " + message) }
        }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-display-check-\(UUID())")
        let workspace = Workspace(applicationSupportDirectory: root)
        defer { workspace.stopAll(); try? FileManager.default.removeItem(at: root) }
        let server = Server(host: "fixture.invalid"), context = try SSHLaunchContext(server: Server(host: "fixture.invalid"))
        FileManager.default.createFile(atPath: context.controlPath, contents: Data())
        let ssh = TerminalSession(label: "Synthetic transport", executable: "/bin/cat", arguments: [], server: server, context: context)
        ssh.isRunning = true
        let session = TerminalSession(label: "Synthetic Codex", executable: "/bin/cat", arguments: [])
        session.isCodexSession = true
        let bridge = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
        defer { bridge.stop() }
        workspace.sessions = [ssh, session]
        bridge.start(); bridge.allowed.insert(ssh.id)
        try bridge.grantExecution(ssh.id, limits: .init(commands: 1, alwaysAllow: true), association: session.id)
        bridge.ownExecution(session.id, tab: session.id)
        session.codexExecutionBridge = bridge; session.codexTargetSessionID = ssh.id
        let script = (0..<80).map { "# 行 \($0)\t\"quotes\" $HOME" }.joined(separator: "\n") + "\ntrue\n"
        _ = try bridge.read("execute_command", arguments: ["session_id": ssh.id.uuidString, "command": script, "reason": "Display state fixture"], client: session.id.uuidString)
        let record = bridge.executionRecords.last!
        record.process?.cancel(force: true)
        let end = Date().addingTimeInterval(2)
        while record.isRunning && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
        try require(!record.isRunning, "local mux-only fixture did not exit")
        record.process = nil; record.state = "completed"
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1200, height: 850), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: TerminalPane(session: session))
        window.contentView = host; window.orderFront(nil)
        defer { window.close() }
        func settle() { bridge.objectWillChange.send(); RunLoop.main.run(until: Date().addingTimeInterval(0.22)); host.layoutSubtreeIfNeeded() }
        settle(); settle()
        try require(session.terminal.getTerminal().rows > 10, "terminal not laid out")
        let metadata = TerminalDiagnosticTrace.state(session.terminal)
        try require(metadata.viewHeight == Double(session.terminal.bounds.height) && metadata.windowHeight == Double(window.frame.height) && metadata.liveResize == false,
                    "Diagnostics cannot distinguish a host layout resize from a user window resize")
        let language = LanguagePreferences.shared, originalLanguage = LanguagePreferences.shared.selection
        defer { language.selection = originalLanguage }
        session.terminal.changeScrollback(2000)
        func transcript(_ range: Range<Int>) -> String { range.map { "READING_\($0)\r\n" }.joined() }
        func feed(_ value: String) { session.terminal.dataReceived(slice: Array(value.utf8)[...]) }
        for width in [540, 1200] {
            window.setContentSize(NSSize(width: width, height: 850)); settle(); settle()
            let original = session.terminal.getTerminal().rows, columns = session.terminal.getTerminal().cols
            feed("\u{1b}[3J\u{1b}[2J\u{1b}[H" + transcript(0..<1000))
            session.terminal.scrollTo(row: 700)
            var reading = 700
            for locale in [InterfaceLanguage.english, .chinese] {
                language.selection = locale
                for alwaysAllow in [true, false] {
                    record.state = "completed"
                    bridge.setAlwaysAllowExecution(session.id, enabled: alwaysAllow)
                    for state in ["running", "completed", "running", "completed", "queued", "rejected", "awaiting_approval", "failed"] {
                      try autoreleasepool {
                        feed("\u{1b}[?2026h\u{1b}[3J\u{1b}[2J\u{1b}[H" + transcript(0..<100))
                        record.state = state; settle()
                        let actual = session.terminal.getTerminal().rows
                        try require(actual == original && session.terminal.getTerminal().cols == columns,
                            "state \(state) resized terminal \(original) -> \(actual) rows without a window resize")
                        session.terminal.scrollHistory(lines: 1); reading -= 1
                        try require(session.terminal.scrollbackReplay.isHolding, "state change exposed a partial replay while scrolling")
                        feed(transcript(100..<1000) + "\u{1b}[?2026l")
                        try require(session.terminal.getTerminal().buffer.yDisp == reading &&
                            session.terminal.getTerminal().getLine(row: 0)?.translateToString(trimRight: true) == "READING_\(reading)",
                            "state/output/scroll overlap lost the exact reading position")
                      }
                    }
                }
            }
        }
        record.state = "awaiting_approval"; settle()
        func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
        guard let button = descendants(host).compactMap({ $0 as? NSButton }).first(where: { $0.identifier?.rawValue == "codex.execution.details" }) else {
            throw ConfigurationError.invalid("Missing real command details button")
        }
        let rowsBeforeDetails = session.terminal.getTerminal().rows
        button.performClick(nil); RunLoop.main.run(until: Date().addingTimeInterval(0.12))
        let shown = NSApp.windows.filter(\.isVisible).compactMap(\.contentView).flatMap(descendants)
        guard let text = shown.compactMap({ $0 as? NSTextView }).first(where: { $0.identifier?.rawValue == "codex.execution.command-script" }),
              let scroll = text.enclosingScrollView else { throw ConfigurationError.invalid("Details did not open the full script") }
        try require(text.string == script && !text.isEditable && text.isSelectable && scroll.hasVerticalScroller && text.frame.height > scroll.contentSize.height,
                    "Long script changed, clipped or was not scrollable")
        let pasteboard = NSPasteboard.general
        let saved = pasteboard.pasteboardItems?.map { item in item.types.compactMap { type in item.data(forType: type).map { (type, $0) } } } ?? []
        do {
            defer {
                pasteboard.clearContents()
                let items = saved.map { values -> NSPasteboardItem in
                    let item = NSPasteboardItem(); for (type, data) in values { item.setData(data, forType: type) }; return item
                }
                if !items.isEmpty { pasteboard.writeObjects(items) }
            }
            text.selectAll(nil); text.copy(nil)
            try require(pasteboard.string(forType: .string) == script, "Details copy changed LF, tabs, quotes, Unicode or trailing newline")
        }
        button.performClick(nil); settle()
        try require(session.terminal.getTerminal().rows == rowsBeforeDetails, "Opening/closing details resized the PTY")
        bridge.revokeExecution(session.id); settle()
        try require(session.terminal.getTerminal().rows == rowsBeforeDetails, "Authorization revocation resized the PTY")
        func targetLabel() throws -> NSTextField {
            guard let field = descendants(host).compactMap({ $0 as? NSTextField }).first(where: { $0.identifier?.rawValue == "codex.current.ssh" }) else {
                throw ConfigurationError.invalid("Current SSH banner is missing")
            }
            return field
        }
        try require(try targetLabel().stringValue.contains(ssh.label), "Banner does not identify the actual bound SSH")
        ssh.label = "Renamed target " + String(repeating: "long ", count: 60); settle()
        try require(try targetLabel().stringValue.contains(ssh.label), "Banner did not update the current target name")
        ssh.isRunning = false; settle()
        try require(try targetLabel().stringValue.contains(L10n.text("SSH 已断开")), "Banner hides a disconnected target")
        workspace.sessions.removeAll { $0.id == ssh.id }; settle()
        try require(try targetLabel().stringValue.contains(L10n.text("SSH 已断开")), "Closed target disappeared without a disconnect indication")
        try require(session.terminal.getTerminal().rows == rowsBeforeDetails, "Target state/name changes resized the PTY")
        print("PASS: Codex command state changes preserve real terminal geometry")
    }

    static func synchronizedFrames() throws {
        func require(_ value: Bool, _ message: String) throws {
            if !value { throw ConfigurationError.invalid("Codex synchronized presentation: " + message) }
        }
        let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 800, height: 420))
        view.usesApplicationScrolling = true
        view.nativeBackgroundColor = .black; view.nativeForegroundColor = .white
        let window = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false; window.contentView = view; window.orderFront(nil)
        defer { window.close() }
        view.resize(cols: 60, rows: 18)
        func feed(_ value: String) { view.dataReceived(slice: Array(value.utf8)[...]) }
        var imageNumber = 0
        func pixels() throws -> Data {
            guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds), bitmap.samplesPerPixel == 4,
                  let data = bitmap.bitmapData else { throw ConfigurationError.invalid("Missing display bitmap") }
            view.cacheDisplay(in: view.bounds, to: bitmap)
            if let directory = ProcessInfo.processInfo.environment["MYTERM_CHECK_SNAPSHOTS"],
               let png = bitmap.representation(using: .png, properties: [:]) {
                let folder = URL(fileURLWithPath: directory)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try png.write(to: folder.appendingPathComponent("codex-frame-\(imageNumber).png"))
            }
            imageNumber += 1
            var mask = Data()
            let width = max(1, bitmap.pixelsWide - 30)
            for y in 0..<bitmap.pixelsHigh {
                for x in 0..<width {
                    let p = data + y * bitmap.bytesPerRow + x * 4
                    mask.append(max(p[0], max(p[1], p[2])) > 100 ? 1 : 0)
                }
            }
            return mask
        }
        feed("\u{1b}[?25l\u{1b}[2J\u{1b}[HCOMMITTED FRAME\r\n" + String(repeating: "previous complete line\r\n", count: 8))
        let committed = try pixels()
        try require(committed.contains(1), "fixture has no visible text")
        feed("\u{1b}[?2026h\u{1b}[2J\u{1b}[HUNCOMMITTED HALF FRAME")
        try require(view.getTerminal().synchronizedOutputActive, "mode 2026 was not negotiated")
        try require(view.getTerminal().getLine(row: 0)?.translateToString(trimRight: true).contains("UNCOMMITTED") == true,
                    "parsing stopped during synchronized output")
        let held = try pixels()
        try require(held == committed, "forced AppKit draw exposed an intermediate clear/repaint")
        let key = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!
        view.keyDown(with: key)
        try require(view.sent == [97] && (try pixels()) == committed, "presentation hold blocked input or exposed live cells on input")
        feed("\r\nCOMMITTED NEW FRAME\u{1b}[?2026l")
        try require(try pixels() != committed, "sync commit did not reveal new content")
        // No idle drawing gap is required between consecutive frames. Once a
        // held frame was requested, the next safe boundary must advance it.
        let previous = try pixels()
        feed("\u{1b}[?2026h\u{1b}[2J\u{1b}[Hfirst continuous frame")
        try require(try pixels() == previous, "continuous frame exposed partial text")
        feed("\u{1b}[?2026l\u{1b}[?2026h")
        let advanced = try pixels()
        try require(advanced != previous, "continuous synchronized output stayed on an obsolete frame")
        feed("\u{1b}[2J\u{1b}[Hsecond unfinished frame")
        try require(try pixels() == advanced, "continuous frame exposed its next unfinished update")
        feed("\u{1b}[?2026l")
        func backgroundAlpha() throws -> CGFloat {
            guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw ConfigurationError.invalid("Missing alpha bitmap") }
            view.cacheDisplay(in: view.bounds, to: bitmap)
            guard let color = bitmap.colorAt(x: bitmap.pixelsWide / 2, y: 2) else { throw ConfigurationError.invalid("Missing alpha sample") }
            return color.alphaComponent
        }
        window.isOpaque = false; window.backgroundColor = .clear
        view.nativeBackgroundColor = NSColor(calibratedRed: 0.1, green: 0.2, blue: 0.3, alpha: 0.45)
        let alpha = try backgroundAlpha()
        feed("\u{1b}[?2026h\u{1b}[2J\u{1b}[Hpartial transparent frame")
        try require(abs((try backgroundAlpha()) - alpha) < 0.02 && abs((view.layer?.backgroundColor?.alpha ?? 0) - 0.45) < 0.02,
                    "synchronized image doubled or removed the translucent theme background")
        feed("\u{1b}[?2026l"); view.nativeBackgroundColor = .black
        let calls = view.draws
        feed((0..<120).map { "\u{1b}[?2026h\u{1b}[1;1Hframe \($0)\u{1b}[?2026l" }.joined())
        try require(view.draws - calls <= 1, "coalesced frames recaptured the surface for every protocol batch")
        let beforeTimeout = try pixels()
        feed("\u{1b}[?2026h\u{1b}[2J\u{1b}[Hwatchdog release")
        try require(try pixels() == beforeTimeout, "unclosed sync did not initially hold presentation")
        let timeout = Date().addingTimeInterval(1.5)
        while view.getTerminal().synchronizedOutputActive && Date() < timeout { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!view.getTerminal().synchronizedOutputActive && (try pixels()) != beforeTimeout, "protocol watchdog left the previous frame stuck")
        feed("\u{1b}[?2026h\u{1b}[Hresize during a frame")
        view.resize(cols: 61, rows: 19)
        try require(!view.getTerminal().synchronizedOutputActive, "resize retained a stale synchronized frame")
        print("PASS: synchronized output keeps the last complete visible frame during forced AppKit draws")
        print("PASS: synchronized presentation preserves input, coalesces 120 frames, releases on timeout and resize")

        view.resize(cols: 242, rows: 59)
        let viewportSize = view.getOptimalFrameSize().size
        window.setContentSize(viewportSize); view.setFrameSize(viewportSize)
        feed("\u{1b}[2J\u{1b}[H" + (0..<55).map { "\($0) " + String(repeating: "viewport text ", count: 16) + "\r\n" }.joined())
        view.needsDisplay = true; view.displayIfNeeded()
        let started = ProcessInfo.processInfo.systemUptime
        var memoryBefore = rusage(); getrusage(RUSAGE_SELF, &memoryBefore)
        for frame in 0..<60 {
            autoreleasepool {
                feed("\u{1b}[?2026h\u{1b}[1;1Hspinner \(frame)\u{1b}[?2026l")
                view.needsDisplay = true; view.displayIfNeeded()
            }
        }
        let elapsed = ProcessInfo.processInfo.systemUptime - started
        var memoryAfter = rusage(); getrusage(RUSAGE_SELF, &memoryAfter)
        print("PROFILE: 60 full-size 242x59 committed frames \(String(format: "%.3f", elapsed))s, peak RSS growth \(max(0, memoryAfter.ru_maxrss - memoryBefore.ru_maxrss)) bytes")
        try view.setUseMetal(true)
        guard let metal = view.subviews.compactMap({ $0 as? MTKView }).first else { throw ConfigurationError.invalid("Metal renderer missing") }
        metal.draw()
        let firstFrame = Date().addingTimeInterval(3)
        while view.metalRendererStatus.presentedFrameCount == 0 && Date() < firstFrame { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(view.metalRendererStatus.presentedFrameCount > 0, "Metal fixture never presented a frame")
        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
        let count = view.metalRendererStatus.presentedFrameCount
        feed("\u{1b}[?2026h\u{1b}[Hpartial Metal frame")
        metal.draw(); RunLoop.main.run(until: Date().addingTimeInterval(0.08))
        try require(view.metalRendererStatus.presentedFrameCount == count, "forced Metal draw presented an incomplete synchronized frame")
        feed("\u{1b}[?2026l"); metal.draw()
        let commit = Date().addingTimeInterval(3)
        while view.metalRendererStatus.presentedFrameCount == count && Date() < commit { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(view.metalRendererStatus.presentedFrameCount > count, "Metal did not resume after sync commit")
        try view.setUseMetal(false)
        print("PASS: actual Metal frame presentation waits for synchronized-output commit")
    }

    /// Real CLI bytes, recorded only from a synthetic thread and local provider.
    static func capturedCLI(path: String) throws {
        struct Event: Decodable { let rows: Int?; let columns: Int?; let data: String? }
        func require(_ value: Bool, _ message: String) throws {
            if !value { throw ConfigurationError.invalid("Real Codex display: " + message) }
        }
        let events = try JSONDecoder().decode([Event].self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let view = RecordingTerminal(frame: NSRect(x: 0, y: 0, width: 1200, height: 800))
        view.usesApplicationScrolling = true; view.changeScrollback(5000)
        let window = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false; window.contentView = view; window.orderFront(nil)
        defer { window.close() }
        func foreground() throws -> Data {
            let scale = window.backingScaleFactor, size = view.bounds.size
            let width = Int(ceil(size.width * scale)), height = Int(ceil(size.height * scale))
            guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 0),
                let context = NSGraphicsContext(bitmapImageRep: bitmap), let data = bitmap.bitmapData else {
                throw ConfigurationError.invalid("Missing real-stream raster")
            }
            memset(data, 0, bitmap.bytesPerRow * bitmap.pixelsHigh)
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = context
            context.cgContext.scaleBy(x: scale, y: scale); context.cgContext.clear(view.bounds)
            view.draw(view.bounds) // Only glyphs/background cells, excluding caret subviews.
            NSGraphicsContext.restoreGraphicsState()
            // Compare every RGBA byte directly, rather than an interpreted text
            // result or a slow per-pixel Swift loop in a Debug build.
            return Data(bytes: data, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
        }
        var held: Data?, checks = 0, resizes = 0, committed = false
        for event in events {
          try autoreleasepool {
            if let rows = event.rows, let cols = event.columns {
                try require((6...200).contains(rows) && (32...500).contains(cols), "invalid recorded dimensions")
                held = nil; view.resize(cols: cols, rows: rows)
                let size = view.getOptimalFrameSize().size
                window.setContentSize(size); view.setFrameSize(size); view.resize(cols: cols, rows: rows)
                resizes += 1; return
            }
            guard let encoded = event.data, let data = Data(base64Encoded: encoded) else { throw ConfigurationError.invalid("Invalid synthetic CLI byte event") }
            if data == Data("\u{1b}[?2026h".utf8), !view.getTerminal().synchronizedOutputActive { held = try foreground() }
            let wasSynchronized = view.getTerminal().synchronizedOutputActive
            let clears = view.getTerminal().scrollbackClearCount
            view.dataReceived(slice: Array(data)[...])
            if committed && !wasSynchronized && view.getTerminal().scrollbackClearCount > clears {
                throw ConfigurationError.invalid("Real Codex cleared history outside a synchronized frame")
            }
            if view.getTerminal().synchronizedOutputActive, let held {
                try require(try foreground() == held, "real CLI partial frame changed visible pixels")
                checks += 1
            } else {
                if wasSynchronized { committed = true }
                held = nil
            }
          }
        }
        let history = view.getTerminal().getHostSnapshot(screen: false, maximumRows: 5000).text
        for row in 0..<160 {
            let marker = String(format: "DISPLAY_ROW_%04d", row)
            try require(history.components(separatedBy: marker).count == 2, "missing or duplicate synthetic transcript row \(row)")
        }
        try require(checks > 0 && resizes == 5 && view.getTerminal().scrollbackClearCount > 0,
                    "real CLI fixture did not exercise synchronized resize/replay")
        try require(!view.getTerminal().synchronizedOutputActive, "real CLI capture ended with an uncommitted frame")
        print("PASS: real CLI bytes: \(checks) partial-frame pixel checks, five size settings, 160 unique history rows; no unsafe clear or duplicated/missing transcript")
    }
}
