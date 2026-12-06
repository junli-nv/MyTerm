import AppKit
import MyTermCore

enum SettingsTabsCheck {
    static func run() throws {
        try CodexBridgeCheck.run()
        try CodexConversationChooserCheck.run()
        try HistorySettingsCheck.run()
        try CredentialSettingsCheck.run()
        try SSHKeySettingsCheck.run()
        let controller = MouseSettingsController.shared
        let language = LanguagePreferences.shared, original = LanguagePreferences.shared.selection
        let originalPage = controller.selection.page
        let preferences = MousePreferences.shared
        let originalSelectionMode = preferences.textSelectionMode
        controller.present()
        defer {
            language.selection = original
            controller.selection.page = originalPage
            preferences.textSelectionMode = originalSelectionMode
            controller.window?.orderOut(nil)
        }
        let window = controller.window!, root = window.contentView!
        func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
        func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.15)); root.layoutSubtreeIfNeeded() }
        func require(_ condition: Bool, _ message: String) throws {
            if !condition { throw ConfigurationError.invalid("Settings tabs: " + message) }
        }
        try require(window.collectionBehavior.contains(.moveToActiveSpace), "Settings must follow the active desktop")
        try require(!window.collectionBehavior.contains(.canJoinAllSpaces), "Settings must not appear on every desktop")
        for (visit, locale) in [InterfaceLanguage.english, .chinese, .english, .chinese].enumerated() {
            let selected = controller.selection.page
            language.selection = locale
            settle()
            try require(controller.selection.page == selected, "Locale change lost the selected page")
            window.setContentSize(NSSize(width: visit < 2 ? 940 : 1080, height: visit < 2 ? 620 : 760))
            settle()
            let tabs = descendants(root).compactMap { $0 as? SettingsNativeTab }
            try require(tabs.count == SettingsPage.allCases.count, "All settings categories must remain visible")
            let frames = tabs.map { $0.convert($0.bounds, to: root) }.sorted { $0.minY < $1.minY }
            for index in 1..<frames.count {
                try require(abs(frames[index].minX - frames[0].minX) < 1 && frames[index].minY >= frames[index - 1].maxY,
                            "Settings categories must be vertically stacked without overlap")
            }
            for page in SettingsPage.allCases {
                guard let tab = tabs.first(where: { $0.identifier?.rawValue == "settings.tab." + page.rawValue }) else {
                    throw ConfigurationError.invalid("Settings tab missing")
                }
                let frame = tab.convert(tab.bounds, to: root)
                try require(root.bounds.contains(frame) && frame.width >= 100 && frame.height >= 36, "Tab \(page.rawValue) is clipped: \(frame), root \(root.bounds)")
                try require(tab.title == L10n.text(page.title), "Stale tab translation")
                let point = tab.convert(NSPoint(x: tab.bounds.midX, y: tab.bounds.midY), to: nil)
                let now = ProcessInfo.processInfo.systemUptime
                let up = NSEvent.mouseEvent(with: .leftMouseUp, location: point, modifierFlags: [], timestamp: now + 0.01, windowNumber: window.windowNumber, context: nil, eventNumber: 2, clickCount: 1, pressure: 0)!
                NSApp.postEvent(up, atStart: true)
                window.sendEvent(NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: now, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!)
                settle()
                try require(controller.selection.page == page, "Actual tab click did not select page")
                try require(tab.state == .on, "Selected tab is not indicated")
                if page == .terminal {
                    guard let popup = descendants(root).compactMap({ $0 as? NSPopUpButton }).first(where: {
                        $0.identifier?.rawValue == "terminal.selectionMode"
                    }) else { throw ConfigurationError.invalid("Text-selection mode picker missing") }
                    try require(popup.itemTitles == TerminalSelectionMode.allCases.map { L10n.text($0.title) }, "Selection mode titles did not follow locale")
                    popup.scrollToVisible(popup.bounds)
                    settle()
                    try require(popup.visibleRect.height > 10 && root.bounds.contains(popup.convert(popup.bounds, to: root)), "Selection mode picker is clipped")
                    try require(popup.bounds.width >= 150 && popup.bounds.width <= 220, "Selection mode picker is excessively wide")
                    for (index, mode) in TerminalSelectionMode.allCases.enumerated() {
                        popup.selectItem(at: index)
                        try require(popup.sendAction(popup.action, to: popup.target), "Selection mode native action was not dispatched")
                        settle()
                        try require(preferences.textSelectionMode == mode && popup.titleOfSelectedItem == L10n.text(mode.title), "Selection mode picker did not update its preference")
                        let titleWidth = (popup.titleOfSelectedItem ?? "").size(withAttributes: [.font: popup.font ?? NSFont.systemFont(ofSize: 13)]).width
                        try require(titleWidth + 28 <= popup.bounds.width, "Selection mode title is truncated")
                        try TerminalSelectionModeCheck.verifySettingsEffect(preferences)
                    }
                    if let index = CommandLine.arguments.firstIndex(of: "--selection-settings-snapshots"), CommandLine.arguments.indices.contains(index + 1),
                       let bitmap = root.bitmapImageRepForCachingDisplay(in: root.bounds) {
                        root.cacheDisplay(in: root.bounds, to: bitmap)
                        let directory = URL(fileURLWithPath: CommandLine.arguments[index + 1])
                        try bitmap.representation(using: .png, properties: [:])?.write(to: directory.appendingPathComponent("selection-\(locale.rawValue)-\(visit).png"))
                    }
                    let scrolls = descendants(root).compactMap { $0 as? NSScrollView }
                    try require(!scrolls.isEmpty, "Terminal/history settings are not scrollable")
                    for scroll in scrolls {
                        if let document = scroll.documentView {
                            try require(document.frame.width <= scroll.contentView.bounds.width + 1, "History settings overflow horizontally")
                        }
                    }
                }
                if page == .jumps {
                    try require(controller.selection.workspace != nil, "Jump manager has no workspace")
                    try require(descendants(root).contains(where: { $0 is NSScrollView }), "Jump manager is empty")
                }
                if page == .theme {
                    try require(descendants(root).contains(where: { $0 is NSScrollView }), "Theme page is empty")
                    if let index = CommandLine.arguments.firstIndex(of: "--theme-snapshots"), CommandLine.arguments.indices.contains(index + 1),
                       let bitmap = root.bitmapImageRepForCachingDisplay(in: root.bounds) {
                        root.cacheDisplay(in: root.bounds, to: bitmap)
                        let directory = URL(fileURLWithPath: CommandLine.arguments[index + 1])
                        try bitmap.representation(using: .png, properties: [:])?.write(to: directory.appendingPathComponent("settings-\(locale.rawValue).png"))
                    }
                }
            }
        }
        print("PASS: complete settings window: repeated live locale changes, seven visible vertical categories, actual mouse clicks and retained selection")
    }
}
