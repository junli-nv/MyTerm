import AppKit
import SwiftTerm
import MyTermCore
import Combine

class MouseTerminalView: LocalProcessTerminalView {
    private(set) var historySearch: TerminalHistorySearch?
    lazy var scrollbackReplay = CodexScrollbackReplay(view: self)
    override func draw(_ dirtyRect: NSRect) {
        if !scrollbackReplay.draw(in: bounds) { super.draw(dirtyRect) }
    }
    override func willClearScrollback(source: SwiftTerm.Terminal) { scrollbackReplay.begin() }
    override func synchronizedOutputDidCommit(source: SwiftTerm.Terminal) {
        super.synchronizedOutputDidCommit(source: source)
        scrollbackReplay.receivedOutput()
    }
    override func bufferActivated(source: SwiftTerm.Terminal) {
        scrollbackReplay.cancel()
        super.bufferActivated(source: source)
    }
    override func scrollHistory(lines: Int) {
        if !scrollbackReplay.scroll(lines: lines) { super.scrollHistory(lines: lines) }
    }
    func showHistorySearch() {
        if historySearch == nil {
            let bar = TerminalHistorySearch(terminal: self)
            historySearch = bar; addSubview(bar)
        }
        positionHistorySearch()
        historySearch?.show()
    }
    func navigateHistorySearch(next: Bool) {
        if historySearch == nil || historySearch?.isHidden == true { showHistorySearch() }
        historySearch?.navigate(next: next)
    }
    private func positionHistorySearch() {
        let width = min(420, max(0, bounds.width - 16))
        historySearch?.frame = NSRect(x: max(8, bounds.width - width - 8), y: isFlipped ? 8 : max(0, bounds.height - 104), width: width, height: 96)
    }
    override func layout() { super.layout(); positionHistorySearch() }
    override func performFindPanelAction(_ sender: Any?) {
        guard let item = sender as? NSMenuItem else { return }
        switch item.tag {
        case Int(NSFindPanelAction.next.rawValue): navigateHistorySearch(next: true)
        case Int(NSFindPanelAction.previous.rawValue): navigateHistorySearch(next: false)
        default: showHistorySearch()
        }
    }
    override func performTextFinderAction(_ sender: Any?) {
        guard let item = sender as? NSMenuItem else { return }
        switch NSTextFinder.Action(rawValue: item.tag) {
        case .nextMatch: navigateHistorySearch(next: true)
        case .previousMatch: navigateHistorySearch(next: false)
        case .hideFindInterface: historySearch?.dismissSearch()
        default: showHistorySearch()
        }
    }
    let diagnosticTrace = TerminalDiagnosticTrace()
    var onPaneFocus: (() -> Void)?
    var paneIsActive = true
    /// Built-in Codex owns its full-screen navigation; tmux speed/page preferences must not alter it.
    var usesApplicationScrolling = false
    private var tmuxPrefixInput = TmuxPrefixInput()
    private var fullscreenScrollGesture = FullscreenScrollGesture()
    private var lastFullscreenScrollMode: FullscreenScrollMode?

    override func scrollWheel(with event: NSEvent) {
        let previousRow = getTerminal().buffer.yDisp
        defer { diagnosticTrace.scroll(event, previousRow: previousRow, view: self) }
        let mode: FullscreenScrollMode = usesApplicationScrolling ? .standard : preferences.fullscreenScroll
        if lastFullscreenScrollMode != mode {
            fullscreenScrollGesture.reset(); lastFullscreenScrollMode = mode
        }
        guard event.hasPreciseScrollingDeltas, getTerminal().isDisplayBufferAlternate,
              event.modifierFlags.intersection([.control, .command, .option, .shift]).isEmpty else {
            fullscreenScrollGesture.reset()
            super.scrollWheel(with: event)
            return
        }
        switch mode {
        case .standard:
            fullscreenScrollGesture.reset()
            super.scrollWheel(with: event)
        case .fast:
            fullscreenScrollGesture.reset()
            let original = scrollSensitivity
            scrollSensitivity = original * 4
            defer { scrollSensitivity = original }
            super.scrollWheel(with: event)
        case .pages:
            let page = fullscreenScrollGesture.page(delta: event.scrollingDeltaY,
                began: event.phase.contains(.began), momentum: !event.momentumPhase.isEmpty,
                timestamp: event.timestamp)
            if page != 0 { send(txt: page > 0 ? "\u{1b}[5~" : "\u{1b}[6~") }
        }
    }
    override func resignFirstResponder() -> Bool {
        tmuxPrefixInput.reset()
        fullscreenScrollGesture.reset()
        let result = super.resignFirstResponder()
        diagnosticTrace.record(.focus, view: self)
        return result
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if handleFontZoomKey(event) { return true }
        return super.performKeyEquivalent(with: event)
    }
    private func handleFontZoomKey(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, let window, window.firstResponder === self,
              window.attachedSheet == nil else { return false }
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard modifiers == [.command] || modifiers == [.command, .shift] else { return false }
        let key = event.charactersIgnoringModifiers ?? ""
        let change: Double
        switch key {
        case "+", "=": change = 0.5
        case "-": change = -0.5
        default: return false
        }
        adjustFontSize(by: change)
        return true
    }
    private func adjustFontSize(by change: Double) {
        let preferences = ThemePreferences.shared
        let size = min(36, max(5, preferences.theme.fontSize + change))
        if size != preferences.theme.fontSize { preferences.theme.fontSize = size }
    }
    override func keyDown(with event: NSEvent) {
        scrollbackReplay.cancel()
        diagnosticTrace.beginReturn(event, view: self)
        defer { diagnosticTrace.endReturn(view: self) }
        onPaneFocus?()
        if handleFontZoomKey(event) { return }
        if let text = tmuxPrefixInput.consume(event) {
            selection.active = false
            inputContext?.discardMarkedText()
            unmarkText()
            send(txt: text)
            return
        }
        super.keyDown(with: event)
    }
    override func keyUp(with event: NSEvent) {
        diagnosticTrace.beginReturn(event, view: self, up: true)
        defer { diagnosticTrace.endReturn(view: self) }
        super.keyUp(with: event)
    }
    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        diagnosticTrace.record(.focus, view: self)
        return result
    }
    func returnToCodexInput() {
        guard usesApplicationScrolling, !getTerminal().isDisplayBufferAlternate else { return }
        scrollbackReplay.cancel()
        if canScroll && scrollPosition < 1 { scroll(toPosition: 1) }
    }

    override func insertText(_ string: Any, replacementRange: NSRange) {
        returnToCodexInput()
        let wasComposing = hasMarkedText()
        super.insertText(string, replacementRange: replacementRange)
        if wasComposing { diagnosticTrace.record(.compositionCommit, view: self) }
    }
    var appliedANSI: [ThemeColor]?
    private var highlighting: TerminalOutputHighlighter?
    private var highlightSubscription: AnyCancellable?
    func configureOutputHighlighting(isSSH: Bool, preferences: OutputHighlightPreferences = .shared) {
        highlightSubscription = preferences.$configuration.sink { [weak self] configuration in
            guard let self else { return }
            if !configuration.enabled {
                self.highlighting = nil
                self.rowForegroundProvider = nil
                return
            }
            guard let highlighter = try? TerminalOutputHighlighter(configuration) else { return }
            self.highlighting = highlighter
            self.rowForegroundProvider = { [weak self] row, line, columns in
                guard let self else { return [:] }
                return self.highlighting?.colors(terminal: self.getTerminal(), row: row, line: line, columns: columns, isSSH: isSSH) ?? [:]
            }
        }
    }
    var preferences = MousePreferences.shared
    var zmodem: ZmodemBridge?
    var canUploadFiles: (() -> Bool)?
    var trzszEnabled = false
    var dragUploadProtocol: DragUploadProtocol = .automatic
    private var incomingText: TerminalTranscoder?
    private var outgoingText: TerminalTranscoder?
    func setEncoding(_ encoding: TerminalEncoding) throws {
        let incoming = encoding == .utf8 ? nil : try TerminalTranscoder(from: encoding, to: .utf8)
        let outgoing = encoding == .utf8 ? nil : try TerminalTranscoder(from: .utf8, to: encoding)
        incomingText = incoming; outgoingText = outgoing
    }
    private var reconnectMonitor: Any?
    private var zoomMonitor: Any?
    private var fontZoom = FontZoomGesture()
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let zoomMonitor { NSEvent.removeMonitor(zoomMonitor); self.zoomMonitor = nil }
        fontZoom = FontZoomGesture()
        guard window != nil else { return }
        zoomMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self, let window = self.window, event.window === window,
                  self.visibleRect.contains(self.convert(event.locationInWindow, from: nil)) else { return event }
            let control = event.modifierFlags.contains(.control)
            let change = self.fontZoom.consume(delta: event.scrollingDeltaY,
                inverted: event.isDirectionInvertedFromDevice, precise: event.hasPreciseScrollingDeltas,
                control: control, momentum: !event.momentumPhase.isEmpty,
                began: event.phase.contains(.began), timestamp: event.timestamp)
            guard let change else { return event }
            if change != 0 {
                self.adjustFontSize(by: change)
            }
            return nil
        }
    }
    var reconnectHandler: (() -> Void)? {
        didSet {
            if let reconnectMonitor { NSEvent.removeMonitor(reconnectMonitor); self.reconnectMonitor = nil }
            guard reconnectHandler != nil else { return }
            reconnectMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return self.handleReconnectEvent(event) ? nil : event
            }
        }
    }
    deinit {
        if let reconnectMonitor { NSEvent.removeMonitor(reconnectMonitor) }
        if let zoomMonitor { NSEvent.removeMonitor(zoomMonitor) }
    }
    func handleReconnectKey(_ event: NSEvent) -> Bool {
        guard let reconnectHandler, event.charactersIgnoringModifiers?.lowercased() == "r",
              event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        reconnectHandler(); return true
    }

    func handleReconnectEvent(_ event: NSEvent) -> Bool {
        guard paneIsActive, let window, event.window === window, window.attachedSheet == nil,
              !isHiddenOrHasHiddenAncestor, !visibleRect.isEmpty else { return false }
        let responder = window.firstResponder
        // Controls may retain focus when SSH ends. Allow R there, but never
        // consume text typed in an editor or another terminal.
        if responder is NSTextView || responder is NSTextField { return false }
        if let other = responder as? TerminalView, other !== self { return false }
        return handleReconnectKey(event)
    }

    func showConnectionFailure(_ message: String, reconnectHint: Bool = true) {
        let emulator = getTerminal()
        let previous = emulator.isCurrentBufferAlternate
            ? String(decoding: emulator.getBufferAsData(kind: .alt), as: UTF8.self) : ""
        // Cancel incomplete escape strings; release full-screen rendering and
        // input modes without clearing normal history.
        feed(text: "\u{18}\u{1b}\\\u{1b}[?2026l")
        if emulator.isCurrentBufferAlternate { feed(text: "\u{1b}[?47l") }
        feed(text: "\u{1b}[0m\u{1b}[?6l\u{1b}[?69l\u{1b}[r\u{1b}[?7h\u{1b}[?25h\u{1b}[?1000l\u{1b}[?1002l\u{1b}[?1003l\u{1b}[?1006l\u{1b}[?2004l")
        // Resetting origin/margins homes the cursor. Append below the screen,
        // so neither the snapshot nor the hint overwrites existing rows.
        feed(text: "\u{1b}[\(emulator.rows);1H")
        func printable(_ text: String) -> String {
            String(String.UnicodeScalarView(text.unicodeScalars.filter {
                $0 == "\n" || $0 == "\t" || !CharacterSet.controlCharacters.contains($0)
            }))
        }
        let snapshot = printable(previous).trimmingCharacters(in: .newlines)
        if !snapshot.isEmpty {
            feed(text: "\r\n[\(L10n.text("断开前的全屏画面"))]\r\n" + snapshot.replacingOccurrences(of: "\n", with: "\r\n"))
        }
        let hint = reconnectHint ? " · " + L10n.text("按 R/r 重新连接") : ""
        feed(text: "\r\n[\(printable(message))\(hint)]\r\n")
        scroll(toPosition: 1)
        needsDisplay = true
    }

    override func bell(source: Terminal) {
        guard !preferences.disableBell else { return }
        super.bell(source: source)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard canUploadFiles?() == true, zmodem?.active == false, zmodem?.awaitingReceiver == false,
              !droppedFiles(sender).isEmpty else { return [] }
        return .copy
    }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard canUploadFiles?() == true else { return false }
        return uploadDroppedFiles(droppedFiles(sender))
    }
    @discardableResult func uploadDroppedFiles(_ urls: [URL]) -> Bool {
        guard zmodem?.active != true, zmodem?.awaitingReceiver != true else { return false }
        let useTrzsz = trzszEnabled && (dragUploadProtocol == .trzsz ||
            (dragUploadProtocol == .automatic && getTerminal().isCurrentBufferAlternate))
        if useTrzsz {
            do {
                let data = try TrzszIntegration.dragInput(urls)
                process.send(data: Array(data)[...])
                return true
            } catch { zmodem?.status = error.localizedDescription; return false }
        }
        return zmodem?.uploadDroppedFiles(urls) == true
    }
    private func droppedFiles(_ sender: NSDraggingInfo) -> [URL] {
        (sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
    }

    override func dataReceived(slice: ArraySlice<UInt8>) {
        let visible = zmodem?.consume(Data(slice)) ?? Data(slice)
        let bytes = incomingText?.convert(Array(visible)) ?? Array(visible)
        if !bytes.isEmpty {
            super.dataReceived(slice: bytes[...])
            scrollbackReplay.receivedOutput()
            diagnosticTrace.output(count: bytes.count, view: self)
        }
    }
    override func send(source: TerminalView, data: ArraySlice<UInt8>) {
        guard reconnectHandler == nil else { return }
        guard zmodem?.active != true, zmodem?.awaitingReceiver != true else { return }
        let bytes = outgoingText?.convert(Array(data)) ?? Array(data)
        if !bytes.isEmpty { diagnosticTrace.sent(bytes, view: self); super.send(source: source, data: bytes[...]) }
    }

    override func mouseDown(with event: NSEvent) {
        scrollbackReplay.cancel()
        onPaneFocus?()
        progressiveDoubleClickSelection = true
        singleClickSelectsWhitespaceWord = preferences.textSelectionMode == .singleClickWord
        preferLocalDragSelection = preferences.preferLocalDragSelection
        selection.allowCoordinateSelection = getTerminal().isDisplayBufferAlternate && !usesApplicationScrolling
        super.mouseDown(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        guard preferences.copyOnSelection, mouseUpAllowsLocalCopy,
              selection.active, !selection.getSelectedText().isEmpty else { return }
        copy(self)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        // A paste click arriving from another app must also perform the action,
        // rather than being consumed solely to activate this window.
        if preferences.rightClickPastes, event?.type == .rightMouseDown,
           event?.modifierFlags.contains(.shift) == false { return true }
        return super.acceptsFirstMouse(for: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        scrollbackReplay.cancel()
        onPaneFocus?()
        // A right click does not reliably make an inactive NSWindow key. Setting
        // firstResponder alone leaves subsequent typing in the previous app/window.
        if preferences.rightClickPastes, !event.modifierFlags.contains(.shift) {
            NSApp.activate(ignoringOtherApps: true)
            window?.makeKeyAndOrderFront(nil)
        }
        window?.makeFirstResponder(self)
        if let menu = menu(for: event) {
            NSMenu.popUpContextMenu(menu, with: event, for: self)
        } else {
            // Keep SwiftTerm's paste path, including bracketed paste for supported shells.
            paste(self)
        }
    }

    override func rightMouseUp(with event: NSEvent) {
        // The complete action is handled on mouse down; don't paste or forward a release twice.
    }

    // Join verified soft wraps in every buffer; hard line boundaries are maintained
    // by the emulator as text is advanced, erased and reflowed.
    override func copy(_ sender: Any) {
        writeSelection(preserveLineBreaks: false)
    }
    @objc func copyPreservingScreenLines(_ sender: Any) { writeSelection(preserveLineBreaks: true) }
    private func writeSelection(preserveLineBreaks: Bool) {
        let text = selection.getSelectedText(preserveLineBreaks: preserveLineBreaks)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        if preferences.rightClickPastes && !event.modifierFlags.contains(.shift) { return nil }
        let menu = NSMenu()
        menu.autoenablesItems = false
        let copyItem = menu.addItem(withTitle: L10n.text("复制"), action: #selector(copy(_:)), keyEquivalent: "")
        copyItem.target = self
        copyItem.isEnabled = selection.active && !selection.getSelectedText().isEmpty
        let joined = menu.addItem(withTitle: L10n.text("复制（保留屏幕换行）"), action: #selector(copyPreservingScreenLines(_:)), keyEquivalent: "")
        joined.target = self; joined.isEnabled = copyItem.isEnabled
        let pasteItem = menu.addItem(withTitle: L10n.text("粘贴"), action: #selector(paste(_:)), keyEquivalent: "")
        pasteItem.target = self
        pasteItem.isEnabled = NSPasteboard.general.canReadItem(withDataConformingToTypes: [NSPasteboard.PasteboardType.string.rawValue])
        let selectItem = menu.addItem(withTitle: L10n.text("全选"), action: #selector(selectAll(_:)), keyEquivalent: "")
        selectItem.target = self
        menu.addItem(.separator())
        let settingsItem = menu.addItem(withTitle: L10n.text("鼠标与粘贴设置…"), action: #selector(showMouseSettings), keyEquivalent: "")
        settingsItem.target = self
        return menu
    }

    @objc private func showMouseSettings() { MouseSettingsController.shared.present() }
}
