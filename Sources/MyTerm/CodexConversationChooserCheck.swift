import AppKit
import SwiftUI
import MyTermCore

/// Reported flow: SSH first → choose conversation → manage without changing it → resume on another SSH.
enum CodexConversationChooserCheck {
    static func run() throws {
        func require(_ value: Bool, _ message: String) throws { if !value { throw ConfigurationError.invalid("Conversation chooser: " + message) } }
        func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-conversations-\(UUID())")
        let language = LanguagePreferences.shared, original = language.selection
        defer { language.selection = original; try? FileManager.default.removeItem(at: root) }
        for locale in [InterfaceLanguage.english, .chinese] {
            language.selection = locale
            let directory = root.appendingPathComponent(locale.rawValue)
            let workspace = Workspace(applicationSupportDirectory: directory)
            defer { workspace.stopAll() }
            let serverA = Server(host: "a.invalid"), serverB = Server(host: "b.invalid")
            let a = TerminalSession(label: "SSH A", executable: "/bin/false", arguments: [], server: serverA)
            let b = TerminalSession(label: "SSH B", executable: "/bin/false", arguments: [], server: serverB)
            a.isRunning = true; b.isRunning = true; workspace.sessions = [a, b]
            let bridge = CodexBridge(workspace: workspace, descriptor: directory.appendingPathComponent("bridge.json"), persist: false)
            defer { bridge.stop() }
            bridge.connection.proxyMode = .inherited
            var catalog = CodexClusterCatalog()
            let folder = try catalog.addCluster("Legacy folder"), missing = UUID().uuidString, valid = UUID().uuidString, created = UUID().uuidString
            let path = directory.appendingPathComponent("original-project")
            try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
            let sentinel = path.appendingPathComponent("keep.txt"); try Data("keep".utf8).write(to: sentinel)
            let originalDate = Date(timeIntervalSince1970: 123)
            catalog.conversations = [.init(id: missing, clusterID: folder.id, title: "Deleted discussion", lastOpened: originalDate, directory: path.path),
                .init(id: valid, clusterID: folder.id, title: String(repeating: "长名称 long title ", count: 50), lastOpened: originalDate, directory: path.path)]
            try catalog.recordSSH(.init(id: serverA.id, name: "SSH A", host: serverA.host), conversationID: valid)
            catalog.conversations[1].lastOpened = originalDate
            let index = directory.appendingPathComponent("codex-clusters.json"); try catalog.save(to: index)
            let model = CodexClusterModel(root: directory)
            let metadata = directory.appendingPathComponent("threads.json")
            try JSONSerialization.data(withJSONObject: [valid:["name":catalog.conversations[1].title,"cwd":path.path]]).write(to: metadata)
            let adapter = directory.appendingPathComponent("metadata-adapter")
            let python = ProcessInfo.processInfo.environment["MYTERM_TEST_PYTHON"] ?? "/usr/bin/env python3"
            let script = """
            #!\(python)
            import json,sys,time,uuid
            from pathlib import Path
            store=Path(__file__).with_name('threads.json')
            if 'login' in sys.argv: sys.exit(0)
            if 'app-server' not in sys.argv:
                print('Isolated Codex fixture',flush=True)
                time.sleep(20)
                sys.exit(0)
            for line in sys.stdin:
                req=json.loads(line); method=req.get('method'); params=req.get('params',{})
                if 'id' not in req: continue
                state=json.loads(store.read_text()); result={}; error=None
                if method=='thread/read':
                    tid=params['threadId']
                    if tid==\(String(reflecting: missing)):
                        time.sleep(.35)
                        error={'code':-32600,'message':'no rollout found for thread id '+tid}
                    else: result={'thread':{'id':tid,**state[tid]}}
                elif method=='thread/start':
                    tid=\(String(reflecting: created)); state[tid]={'cwd':params['cwd'],'name':'New'}; result={'thread':{'id':tid}}
                elif method=='thread/name/set': state[params['threadId']]['name']=params['name']
                store.write_text(json.dumps(state))
                print(json.dumps({'id':req['id'],**({'error':error} if error else {'result':result})}),flush=True)
            """
            try script.write(to: adapter, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: adapter.path)
            bridge.connection.executable = adapter.path
            let state = CodexChooserState()
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 480), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: CodexSessionChooser(workspace: workspace, bridge: bridge, selection: state, model: model))
            window.contentView = host; NSApp.activate(ignoringOtherApps: true); window.makeKeyAndOrderFront(nil)
            defer { window.close() }
            func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.12)); host.layoutSubtreeIfNeeded() }
            func button(_ id: String) throws -> NSButton {
                guard let button = descendants(host).compactMap({ $0 as? NSButton }).first(where: { $0.identifier?.rawValue == id && !$0.isHiddenOrHasHiddenAncestor }) else { throw ConfigurationError.invalid("Missing conversation action: " + id) }
                return button
            }
            func click(_ id: String) throws { try button(id).performClick(nil); settle() }
            func finish() throws {
                let end = Date().addingTimeInterval(8)
                while (model.busy || bridge.busy) && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
                settle(); try require(!model.busy && !bridge.busy, "Metadata action remained busy: " + model.message + bridge.message)
            }
            func sheet(_ title: String, name: String? = nil) throws {
                guard let content = window.attachedSheet?.contentView else { throw ConfigurationError.invalid("Missing conversation sheet") }
                if let name {
                    guard let field = descendants(content).compactMap({ $0 as? NSTextField }).first(where: { $0.identifier?.rawValue == "codex.dialog.name" }) else { throw ConfigurationError.invalid("Missing name editor") }
                    field.stringValue = name; (field.currentEditor() as? NSTextView)?.string = name
                }
                guard let button = descendants(content).compactMap({ $0 as? NSButton }).first(where: { $0.title == L10n.text(title) }) else { throw ConfigurationError.invalid("Missing sheet action: " + title) }
                if title == "取消", name == nil, descendants(content).compactMap({ $0 as? NSButton }).contains(where: { $0.title == L10n.text("移除记录") }) {
                    try require(button.keyEquivalent == "\r", "Destructive confirmation did not default to Cancel")
                }
                button.performClick(nil); settle()
            }
            settle()
            try require(!state.resume && !state.allConversations && state.selected == nil && !state.creating, "Initial state silently chose a target/conversation")
            try require(!(try button("codex.conversations.new")).isEnabled && !(try button("codex.chooser.start")).isEnabled, "Conversation actions work before SSH choice")
            try click("codex.ssh." + a.id.uuidString)
            let sshFrame = try button("codex.ssh." + a.id.uuidString).convert(button("codex.ssh." + a.id.uuidString).bounds, to: host)
            let conversation = try button("codex.conversation." + valid)
            let conversationFrame = conversation.convert(conversation.bounds, to: host)
            try require(conversation.frame.width <= host.bounds.width, "Long conversation name expanded the minimum-size window")
            try require(host.isFlipped ? sshFrame.minY < conversationFrame.minY : sshFrame.maxY > conversationFrame.maxY, "SSH is visually below the conversation list")
            try require(!state.resume && model.catalog.clusters == catalog.clusters, "SSH selection created a folder or resumed automatically")
            try click("codex.conversation." + valid)
            try click("codex.ssh." + b.id.uuidString)
            try require(state.resume && state.conversationID == valid && state.allConversations, "Changing SSH overwrote/hid the chosen conversation")
            try require((try button("codex.chooser.start")).title == L10n.text("在所选 SSH 继续"), "Cross-target continuation not explicit")
            b.isRunning = false; settle()
            try require(!(try button("codex.chooser.start")).isEnabled, "Disconnected target remained launchable")
            b.isRunning = true; settle()
            // Default SSH filtering survives replacing the transient terminal tab.
            let a2 = TerminalSession(label: "SSH A reconnected", executable: "/bin/false", arguments: [], server: serverA); a2.isRunning = true
            workspace.sessions = [a2,b]; state.selected = a2.id; state.allConversations = false; settle()
            try require((try button("codex.conversation." + valid)).isEnabled, "Reconnect lost saved-server association")
            try click("codex.page.manage")
            let headings = ["name", "ssh", "opened", "status"].compactMap { id in
                descendants(host).compactMap { $0 as? NSTextField }.first { $0.identifier?.rawValue == "codex.column." + id }
            }
            try require(headings.count == 4, "Approved management table columns are missing")
            let columns = headings.map { $0.convert($0.bounds, to: host) }
            try require(zip(columns, columns.dropFirst()).allSatisfy { pair in pair.0.maxX <= pair.1.minX + 1 } && columns.allSatisfy { host.bounds.contains($0) },
                        "Management columns overlap or overflow the minimum-size window")
            for id in ["codex.page.launch", "codex.page.manage", "codex.conversations.new", "codex.conversations.rename", "codex.conversations.remove", "codex.conversations.refresh"] {
                let control = try button(id)
                try require((control.cell?.cellSize.width ?? 0) <= control.bounds.width + 1, "Localized action title is clipped: " + id)
            }
            language.selection = locale == .english ? .chinese : .english; settle()
            try require((try button("codex.page.manage")).title == L10n.text("对话管理"), "Live language switch left stale conversation controls")
            language.selection = locale; settle()
            try require(!descendants(host).contains(where: { $0.identifier?.rawValue == "codex.folders.manage" || $0.identifier?.rawValue == "codex.conversations.move" }), "Removed grouping entry still visible")
            try click("codex.conversation." + missing)
            try click("codex.page.launch")
            try require(state.conversationID == valid, "Browsing management changed launch conversation")
            try click("codex.page.manage")
            state.managementSearch = "NO_MATCH"; settle()
            try require(!(try button("codex.conversations.remove")).isEnabled, "Search left a hidden destructive selection")
            state.managementSearch = ""; state.managementSSH = serverB.id.uuidString; settle()
            let filtered = descendants(host).filter { $0.identifier?.rawValue == "codex.conversation." + valid && !$0.isHiddenOrHasHiddenAncestor && !$0.visibleRect.isEmpty }
            try require(filtered.isEmpty, "SSH filter includes unrelated conversations: " + filtered.map { "hidden=\($0.isHiddenOrHasHiddenAncestor), rect=\($0.visibleRect), frame=\($0.convert($0.bounds, to: host))" }.joined(separator: "; "))
            state.managementSSH = "all"; settle()
            try click("codex.conversation." + valid)
            try click("codex.conversations.rename"); try sheet("保存", name: "Renamed 运维")
            try finish()
            try require(model.catalog.conversations.first(where: { $0.id == valid })?.title == "Renamed 运维", "Rename not persisted: " + model.message)
            let native = try JSONSerialization.jsonObject(with: Data(contentsOf: metadata)) as! [String:[String:String]]
            try require(native[valid]?["name"] == "Renamed 运维", "Native Codex name differs from MyTerm")
            try require(model.catalog.conversations.first(where: { $0.id == valid })?.lastOpened == originalDate, "Rename changed last-opened time")
            let generation = bridge.launchGeneration
            state.selected = b.id
            try click("codex.conversations.new")
            guard let sheetContent = window.attachedSheet?.contentView,
                  let field = descendants(sheetContent).compactMap({ $0 as? NSTextField }).first(where: { $0.identifier?.rawValue == "codex.dialog.name" }) else { throw ConfigurationError.invalid("New conversation has no name field") }
            try require(field.stringValue == "SSH B", "New name was not taken from selected SSH")
            try sheet("创建对话", name: "SSH B")
            try finish()
            try require(model.catalog.conversations.count == 3 && bridge.launchGeneration == generation && workspace.sessions.count == 2,
                        "Management creation launched a tab or failed: " + model.message)
            try require(model.catalog.conversations.first(where: { $0.id == created })?.sshBindings == nil, "Unlaunched conversation recorded a false association")
            try click("codex.conversations.remove"); try sheet("取消")
            try require(model.catalog.conversations.count == 3, "Cancel removed a record")
            try click("codex.conversations.remove"); try sheet("移除记录")
            try require(model.catalog.conversations.count == 2 && model.catalog.clusters == catalog.clusters, "Removal affected another conversation or legacy folder")
            try click("codex.conversation." + missing)
            try click("codex.conversations.retry")
            try require(model.busy && model.checks[missing] == nil && !(try button("codex.conversations.new")).isEnabled, "Metadata loading did not disable actions")
            try finish()
            try require(model.checks[missing] == .missing && !(try button("codex.conversations.use")).isEnabled, "Missing history can still be resumed")
            try click("codex.conversations.replace"); try sheet("取消")
            try require(model.catalog.conversations.count == 2, "Cancelled independent conversation replaced history")
            b.codexThreadID = valid
            try click("codex.conversation." + valid)
            try require(!(try button("codex.conversations.remove")).isEnabled, "Open conversation can be removed")
            b.codexThreadID = nil
            try click("codex.conversations.use")
            try require(!state.managing && state.conversationID == valid && state.selected == b.id, "Use conversation changed SSH or selected wrong thread")
            state.execute = false
            try click("codex.chooser.start"); try finish()
            try require(bridge.launchGeneration == generation + 1, "Explicit continuation did not launch: " + bridge.message + model.message)
            let saved = try CodexClusterCatalog.load(from: index)
            let final = saved.conversations.first { $0.id == valid }
            try require(final?.sshBindings?.map(\.id) == [serverA.id,serverB.id] && final?.title == "Renamed 运维", "Successful launch failed to record new target or renamed the conversation")
            try require(final?.directory == path.path && final?.clusterID == folder.id && FileManager.default.fileExists(atPath: sentinel.path), "Management changed original cwd/folder/files")
            try require(workspace.sessions.last?.codexTargetSessionID == b.id && workspace.sessions.last?.codexThreadID == valid, "Started on wrong SSH/thread")
            if let folder = ProcessInfo.processInfo.environment["MYTERM_CHECK_SNAPSHOTS"], let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: bitmap)
                let output = URL(fileURLWithPath: folder); try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
                try bitmap.representation(using: .png, properties: [:])?.write(to: output.appendingPathComponent("conversation-chooser-" + locale.rawValue + ".png"))
            }
        }
        print("PASS: bilingual SSH-first chooser, reconnect filtering, explicit cross-target reuse, search/rename/create/remove, busy/missing/cancel protection, native Codex name and cwd preservation")
    }
}
