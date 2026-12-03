import AppKit
import SwiftUI
import MyTermCore

enum SSHKeySettingsCheck {
    static func run() throws {
        let general = NSPasteboard.general
        let savedClipboard = general.pasteboardItems?.map { item in item.types.compactMap { type in item.data(forType: type).map { (type, $0) } } } ?? []
        defer {
            general.clearContents()
            let items = savedClipboard.map { values -> NSPasteboardItem in
                let item = NSPasteboardItem(); for (type, bytes) in values { item.setData(bytes, forType: type) }; return item
            }
            if !items.isEmpty { general.writeObjects(items) }
        }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-key-references-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        func require(_ condition: Bool, _ message: String) throws {
            if !condition { throw ConfigurationError.invalid("SSH key references: " + message) }
        }
        let file = root.appendingPathComponent("fixture-key")
        try Data("synthetic key fixture".utf8).write(to: file)
        try Data("synthetic public fixture".utf8).write(to: URL(fileURLWithPath: file.path + ".pub"))
        let alias = root.appendingPathComponent("alias")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: file)
        let library = SSHKeyLibrary(directory: root)
        guard let key = try library.list().first(where: { $0.name == "fixture-key" }) else {
            throw ConfigurationError.invalid("SSH key fixture missing")
        }
        var server = Server(host: "fixture.invalid", identityFile: file.path)
        server.jumpServers = [SSHJumpServer(host: "hop.invalid", identityFile: alias.path)]
        var references = SSHKeyAssociations.references(server: server, session: "Saved / Fixture")
        references.append(SSHKeyReference(path: root.appendingPathComponent("unused-key").path, session: "Unrelated"))
        let state = SSHKeySettingsState(library: library, references: { references })
        state.refresh()
        try require(state.associations[key.id]?.count == 2, "Direct/jump/symlink association failed")
        let publicURL = URL(fileURLWithPath: file.path + ".pub")
        let publicText = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFixtureOnly 合成注释 'quotes' \\ $\t\r\n"
        let pasteboard = NSPasteboard(name: .init("MyTerm.PublicKeyCheck.\(UUID())"))
        defer { pasteboard.releaseGlobally() }
        try Data(publicText.utf8).write(to: publicURL)
        state.copyPublic(key, to: pasteboard)
        try require(pasteboard.string(forType: .string).map { Data($0.utf8) } == Data(publicText.utf8), "Public-key copy changed Unicode, comments or line endings")
        try require(state.message == "公钥已复制。", "Public-key copy lacks success feedback")
        let updatedPublicText = "ssh-rsa " + String(repeating: "YWJj", count: 300) + " updated 合成注释\n"
        try Data(updatedPublicText.utf8).write(to: publicURL)
        state.copyPublic(key, to: pasteboard)
        try require(pasteboard.string(forType: .string) == updatedPublicText, "Public-key copy used stale text or split a long key")
        try FileManager.default.removeItem(at: publicURL)
        state.copyPublic(key, to: pasteboard)
        try require(pasteboard.string(forType: .string) == updatedPublicText && state.message == "无法读取公钥，请确认同名 .pub 文件存在且可读。", "Missing public key changed clipboard or lacked feedback")
        try Data([0xff, 0xfe]).write(to: publicURL)
        state.copyPublic(key, to: pasteboard)
        try require(pasteboard.string(forType: .string) == updatedPublicText && state.message != "公钥已复制。", "Unreadable public key changed clipboard")
        try Data(updatedPublicText.utf8).write(to: publicURL)
        var confirmations = [Bool]()
        try state.delete(key) { extra, affected in
            confirmations.append(extra)
            if affected.count != 2 { return false }
            return !extra
        }
        try require(confirmations == [false, true], "Referenced key did not require two confirmations")
        try require(FileManager.default.fileExists(atPath: file.path), "Cancelling second confirmation deleted key")
        confirmations = []
        try state.delete(key) { extra, _ in confirmations.append(extra); return false }
        try require(confirmations == [false], "Cancelling first confirmation did not stop deletion")
        // References added after the first alert must still trigger an extra confirmation.
        references = []
        confirmations = []
        try state.delete(key) { extra, _ in
            confirmations.append(extra)
            references = [SSHKeyReference(path: file.path, session: "New reference")]
            return !extra
        }
        try require(confirmations == [false, true] && FileManager.default.fileExists(atPath: file.path), "Stale list bypassed confirmation")
        try state.delete(key) { extra, _ in
            if extra { references.append(SSHKeyReference(path: file.path, session: "Another reference")) }
            return true
        }
        try require(FileManager.default.fileExists(atPath: file.path), "New references during confirmation were ignored")
        let language = LanguagePreferences.shared, original = LanguagePreferences.shared.selection
        defer { language.selection = original }
        func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
        references = (0..<30).map { SSHKeyReference(path: file.path, session: "\($0) " + String(repeating: "关联会话 Long session name ", count: 5)) }
        for locale in [InterfaceLanguage.english, .chinese] {
            language.selection = locale
            let window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 736, height: 550), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            let view = NSHostingView(rootView: SSHKeySettingsView(state: state).environment(\.locale, language.locale))
            view.sizingOptions = []
            window.contentView = view; window.orderFront(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); view.layoutSubtreeIfNeeded()
            try require(view.bounds.width <= 737 && view.bounds.height <= 551, "Key settings fixture exceeded its requested window size")
            let scrolls = descendants(view).compactMap { $0 as? NSScrollView }
            try require(!scrolls.isEmpty, "Key list is not scrollable")
            for scroll in scrolls {
                if let document = scroll.documentView { try require(document.frame.width <= scroll.contentSize.width + 1, "Key list overflows horizontally") }
            }
            // Keep the original long-reference layout check above, then expose
            // the row actions and press the real native copy button.
            let longReferences = references
            references = []; state.refresh()
            RunLoop.main.run(until: Date().addingTimeInterval(0.15)); view.layoutSubtreeIfNeeded()
            if let index = state.keys.firstIndex(where: { $0.id == key.id }) {
                for table in descendants(view).compactMap({ $0 as? NSTableView }) where index < table.numberOfRows {
                    table.scrollRowToVisible(index)
                }
            }
            RunLoop.main.run(until: Date().addingTimeInterval(0.15)); view.layoutSubtreeIfNeeded()
            guard let copy = descendants(view).compactMap({ $0 as? NSButton }).first(where: {
                $0.identifier?.rawValue == "sshkeys.copy." + key.id
            }) else {
                throw ConfigurationError.invalid("Public-key copy button missing")
            }
            try require(copy.title == L10n.text("复制公钥") && copy.accessibilityLabel() == L10n.text("复制公钥") && copy.isEnabled, "Public-key copy button translation/state is stale")
            try require(copy.visibleRect.height > 10 && view.bounds.contains(copy.convert(copy.bounds, to: view)), "Public-key copy button is clipped")
            general.clearContents(); general.setString("public-key UI sentinel", forType: .string)
            copy.performClick(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            try require(general.string(forType: .string) == updatedPublicText && state.message == "公钥已复制。", "Actual public-key copy button did not copy the complete current .pub file")
            if let index = CommandLine.arguments.firstIndex(of: "--public-key-settings-snapshots"), CommandLine.arguments.indices.contains(index + 1),
               let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: bitmap)
                let directory = URL(fileURLWithPath: CommandLine.arguments[index + 1])
                try bitmap.representation(using: .png, properties: [:])?.write(to: directory.appendingPathComponent("public-key-\(locale.rawValue).png"))
            }
            references = longReferences; state.refresh()
        }
        try state.delete(key) { _, _ in true }
        try require(!FileManager.default.fileExists(atPath: file.path), "Confirmed deletion failed")
        try require(!FileManager.default.fileExists(atPath: file.path + ".pub"), "Public key copy was not removed")
        try Data("synthetic unused key".utf8).write(to: file)
        references = []; confirmations = []
        try state.delete(key) { extra, _ in confirmations.append(extra); return true }
        try require(confirmations == [false] && !FileManager.default.fileExists(atPath: file.path), "Unused key deletion required an extra confirmation")
        print("PASS: SSH keys: complete/latest public-key copy, Unicode/comments/newlines, missing/unreadable clipboard preservation, bilingual copy button; references, deletion and scrolling")
    }
}
