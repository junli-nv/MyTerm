import AppKit
import Vision
import SwiftUI
import MyTermCore

enum CodexBridgeCheck {
    static func run() throws {
        try CodexLocalWorkCheck.run()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-codex-check-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        func require(_ condition: Bool, _ message: String) throws {
            if !condition { throw ConfigurationError.invalid("Codex bridge: " + message) }
        }
        let workspace = Workspace(applicationSupportDirectory: root)
        let session = TerminalSession(label: "Synthetic SSH", executable: "/bin/bash", arguments: [], server: Server(host: "fixture.invalid"))
        let hidden = TerminalSession(label: "Hidden SSH", executable: "/bin/bash", arguments: [], server: Server(host: "hidden.invalid"))
        workspace.sessions = [session, hidden]; workspace.selectedID = session.id
        defer { workspace.stopAll() }
        let bridge = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
        defer { bridge.stop() }
        try require(!CodexChooserState().includeHistory && CodexChooserState().selected == nil, "Chooser defaults opt into monitoring or a session")
        let ended = TerminalSession(label: "Codex fixture", executable: "/bin/false", arguments: [], retainOnExit: true)
        var closed = false
        ended.onNormalExit = { closed = true }
        ended.terminal.feed(text: "synthetic startup error: required MCP servers failed to initialize: myterm: No such file or directory (os error 2)")
        ended.handleProcessTermination(exitCode: 256)
        try require(!closed && ended.status.contains("exit=1") && ended.statusBarVisible, "Codex failure closed its tab or hid exit status")
        try require(ended.historySnapshot().text.contains("synthetic startup error"), "Codex error output disappeared")
        try require(ended.status.contains(L10n.text("Codex 找不到 MyTerm MCP 程序。请更新 MyTerm 后重新启动 Codex；外部 Codex 请重新配置 MyTerm MCP。")), "Missing actionable MCP path diagnosis")
        ended.handleProcessTermination(exitCode: 0)
        try require(!closed && ended.status.contains("exit=0"), "Successful Codex exit closed tab")
        let loginCLI = root.appendingPathComponent("fake-codex")
        try "#!/bin/bash\nexit 0\n".write(to: loginCLI, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: loginCLI.path)
        bridge.connection.executable = loginCLI.path
        let sessionCount = workspace.sessions.count
        bridge.launch(login: true)
        let loginDeadline = Date().addingTimeInterval(3)
        while bridge.busy && Date() < loginDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!bridge.busy && workspace.sessions.count == sessionCount && bridge.message.hasPrefix("已保存 Codex"), "Saved login triggered another login tab")
        try require(bridge.loginStatus == "已登录（检测到本地登录凭据）" && !bridge.checkingLogin, "Login result missing dedicated status")
        let savedLoginStatus = bridge.loginStatus
        bridge.connection.proxyMode = .http; bridge.connection.host = "127.0.0.1"; bridge.connection.port = "1"
        bridge.testProxy()
        try require(bridge.testingProxy && bridge.proxyTestStatus.contains("正在测试"), "Proxy progress missing")
        let proxyDeadline = Date().addingTimeInterval(4)
        while bridge.busy && Date() < proxyDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!bridge.testingProxy && bridge.proxyTestStatus.contains("失败") && bridge.loginStatus == savedLoginStatus, "Proxy failure missing or overwrote login state")
        bridge.connection.proxyMode = .inherited
        try require(bridge.configurationIssue == nil && bridge.loginAvailable == true, "Valid configuration dependency failed")
        let correctExecutable = bridge.connection.executable
        bridge.connection.executable = "/missing/codex"
        try require(bridge.configurationIssue != nil && bridge.loginAvailable == nil, "Invalid executable did not invalidate dependency/login")
        let blockedTabs = workspace.sessions.count
        bridge.launch(sessionID: session.id, checkSavedLogin: false)
        try require(workspace.sessions.count == blockedTabs, "Invalid configuration launched analysis")
        bridge.connection.executable = correctExecutable
        bridge.connection.proxyMode = .http; bridge.connection.port = "invalid"
        try require(bridge.configurationIssue != nil, "Invalid proxy did not block startup")
        bridge.connection.proxyMode = .inherited
        var ready = 0
        bridge.checkLogin(onReady: { ready += 1 })
        let readyDeadline = Date().addingTimeInterval(3)
        while bridge.busy && Date() < readyDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(ready == 1, "Saved login did not continue startup")
        try "#!/bin/bash\nexit 1\n".write(to: loginCLI, atomically: true, encoding: .utf8)
        var failureContinued = false
        bridge.checkLogin(onReady: { failureContinued = true })
        let failureDeadline = Date().addingTimeInterval(3)
        while bridge.busy && Date() < failureDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!failureContinued, "Missing credentials started analysis")
        try require(bridge.loginStatus.contains("未找到") && !bridge.checkingLogin && bridge.proxyTestStatus.contains("配置已修改"), "Signed-out result missing or overwrote proxy state")
        let tabsBeforeCancelledLogin = workspace.sessions.count
        var cancelledLoginContinued = false
        bridge.checkLogin(loginIfNeeded: true, shouldContinue: { false }) { cancelledLoginContinued = true }
        let cancelledLoginDeadline = Date().addingTimeInterval(3)
        while bridge.busy && Date() < cancelledLoginDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!cancelledLoginContinued && workspace.sessions.count == tabsBeforeCancelledLogin,
                    "Cancelled login check opened a login or analysis tab")
        var completions = 0
        ended.onProcessExit = { if $0 == 0 { completions += 1 } }
        ended.handleProcessTermination(exitCode: 0)
        ended.handleProcessTermination(exitCode: 0)
        try require(completions == 1, "Login completion ran more than once")
        var stoppedCallback = 0
        ended.onProcessExit = { if $0 == nil { stoppedCallback += 1 } }
        ended.stop(); ended.stop()
        try require(stoppedCallback == 1, "Closing Codex failed to revoke exactly once")
        let registration = try JSONSerialization.data(withJSONObject: ["enabled": true, "transport": ["command": Bundle.main.executableURL!.path, "args": ["--myterm-mcp"]]])
        let fixture = root.appendingPathComponent("registration.json")
        try registration.write(to: fixture)
        try "#!/bin/bash\ncat \"$(dirname \"$0\")/registration.json\"\n".write(to: loginCLI, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: loginCLI.path)
        bridge.checkMCP()
        let mcpDeadline = Date().addingTimeInterval(22)
        while bridge.checkingMCP && Date() < mcpDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(bridge.mcpStatus == "SSH MCP 初始化和工具发现通过" && bridge.mcpHealth?.result.success == true && bridge.mcpCheckedAt != nil && bridge.mcpSecurity?.executableAllowed == true, "Real MCP health check failed: " + bridge.mcpStatus + " " + bridge.mcpDetail)
        bridge.refreshRegistration()
        let registrationDeadline = Date().addingTimeInterval(3)
        while bridge.checkingRegistration && Date() < registrationDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(bridge.registrationStatus == "外部 MCP 已注册，路径正确" && bridge.registrationPath == Bundle.main.executableURL!.path, "Registration status or path missing")
        let badRegistration = try JSONSerialization.data(withJSONObject: ["enabled": true, "transport": ["command": "/missing/MyTerm", "args": ["--myterm-mcp"]]])
        try badRegistration.write(to: fixture)
        bridge.refreshRegistration()
        let mismatchDeadline = Date().addingTimeInterval(3)
        while bridge.checkingRegistration && Date() < mismatchDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(bridge.registrationStatus.contains("不匹配"), "Missing stale registration warning")
        try registration.write(to: fixture)
        try "#!/bin/bash\nif [[ \"$2\" == add ]]; then echo 'fixture registration denied' >&2; exit 7; fi\ncat \"$(dirname \"$0\")/registration.json\"\n".write(to: loginCLI, atomically: true, encoding: .utf8)
        bridge.configureExternal()
        let configureDeadline = Date().addingTimeInterval(3)
        while (bridge.busy || bridge.checkingRegistration) && Date() < configureDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(bridge.registrationError.contains("exit=7") && bridge.registrationError.contains("fixture registration denied"), "Registration failure lost original error")
        try require(bridge.registrationStatus == "外部 MCP 已注册，路径正确", "Registration did not refresh after attempt")
        bridge.start()
        try require(bridge.enabled, "Could not start isolated bridge")
        let other = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
        other.start()
        try require(!other.enabled && bridge.enabled, "Second app replaced the live bridge")
        try require((try bridge.read("list_sessions", arguments: [:])["sessions"] as? [[String: Any]])?.isEmpty == true, "Sharing enabled without per-tab consent")
        let startup = try bridge.prepareSession(session.id)
        try require(!startup.contains("First call capture_history") && startup.contains("wait for my task"), "Default startup requested old SSH history")
        guard let cursorStart = startup.range(of: "initial cursor="),
              let cursorEnd = startup[cursorStart.upperBound...].firstIndex(of: ",") else {
            throw ConfigurationError.invalid("Missing association baseline")
        }
        let startupCursor = String(startup[cursorStart.upperBound..<cursorEnd])
        let baselineRead = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString, "cursor": startupCursor])
        try require(baselineRead["text"] as? String == "" && baselineRead["reset"] as? Bool == false, "Association baseline returned old output")
        session.isRunning = true
        let idle = try bridge.read("watch_output", arguments: ["session_id": session.id.uuidString])
        try require(idle["stopped"] as? Bool == true, "Monitoring worked without opt-in")
        session.terminal.feed(text: "first\r\nSSH fixture ready")
        let first = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString])
        try require((first["text"] as? String)?.contains("SSH fixture ready") == true, "Missing terminal history")
        session.terminal.feed(text: " plus more")
        let next = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString, "cursor": first["cursor"]!])
        try require(next["reset"] as? Bool == false && (next["text"] as? String)?.contains(" plus more") == true, "Incremental append failed")
        session.terminal.feed(text: "\u{1b}[?1049h\u{1b}[Hless current screen")
        let screen = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString, "view": "screen"])
        try require((screen["text"] as? String)?.contains("less current screen") == true, "Alternate screen missing")
        try require((try bridge.read("read_output", arguments: ["session_id": session.id.uuidString])["text"] as? String)?.contains("SSH fixture ready") == true, "Normal history lost in alternate screen")
        let retiredWatch = try bridge.read("watch_output", arguments: ["session_id": session.id.uuidString])
        try require(retiredWatch["stopped"] as? Bool == true && retiredWatch["text"] as? String == "", "Retired monitor returned output")
        session.isRunning = false
        try require((try bridge.read("watch_output", arguments: ["session_id": session.id.uuidString]))["stopped"] as? Bool == true, "Disconnect did not stop monitor")
        session.isRunning = true
        session.terminal.feed(text: "\u{1b}[?1049l")
        let viewport = session.terminal.getTerminal().buffer.yDisp
        session.terminal.feed(text: String(repeating: "中文 long line\r\n", count: 600))
        let limited = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString, "max_bytes": 256])
        try require((limited["text"] as? String)?.utf8.count ?? 99999 <= 256 && limited["truncated"] as? Bool == true, "Byte limit missing")
        let captured = try bridge.read("capture_history", arguments: ["session_id": session.id.uuidString])
        var pageCursor = captured["next_cursor"] as? String, allHistory = ""
        while let cursor = pageCursor {
            let page = try bridge.read("read_history_page", arguments: ["session_id": session.id.uuidString, "cursor": cursor])
            allHistory += page["text"] as? String ?? ""; pageCursor = page["next_cursor"] as? String
        }
        try require(allHistory.utf8.count > 8192 && allHistory.contains("SSH fixture ready"), "Paged history lost early diagnostic output")
        let before = session.terminal.getTerminal().buffer.yDisp
        _ = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString])
        try require(before == session.terminal.getTerminal().buffer.yDisp && viewport >= 0, "Read moved the viewport")
        for args: [String: Any] in [["session_id": hidden.id.uuidString], ["session_id": session.id.uuidString, "max_bytes": 0], ["session_id": session.id.uuidString, "max_lines": true]] {
            do { _ = try bridge.read("read_output", arguments: args); throw ConfigurationError.invalid("Expected rejection") }
            catch { try require(error.localizedDescription != "Expected rejection", "Invalid request accepted") }
        }
        // Exercise the real bundled stdio helper and authenticated socket without
        // loading real credentials, connecting SSH, or making a model request.
        let process = Process(), input = Pipe(), output = Pipe()
        process.executableURL = Bundle.main.executableURL
        process.arguments = ["--myterm-mcp", "--smoke-test"]
        var environment = ProcessInfo.processInfo.environment
        environment["MYTERM_TEST_CODEX_DESCRIPTOR"] = root.appendingPathComponent("bridge.json").path
        process.environment = environment; process.standardInput = input; process.standardOutput = output; process.standardError = FileHandle.nullDevice
        try process.run()
        let requests: [[String: Any]] = [
            ["jsonrpc": "2.0", "id": 1, "method": "initialize", "params": ["protocolVersion": "2025-06-18"]],
            ["jsonrpc": "2.0", "method": "notifications/initialized"],
            ["jsonrpc": "2.0", "id": 2, "method": "tools/list"],
            ["jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": ["name": "list_sessions", "arguments": [:]]],
            ["jsonrpc": "2.0", "id": 4, "method": "tools/call", "params": ["name": "read_output", "arguments": ["session_id": session.id.uuidString, "max_bytes": 256]]],
            ["jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": ["name": "watch_output", "arguments": ["session_id": session.id.uuidString, "max_bytes": 256]]]
        ]
        var initial = try JSONSerialization.data(withJSONObject: requests[0]); initial.append(10)
        try input.fileHandleForWriting.write(contentsOf: initial)
        var descriptor = pollfd(fd: output.fileHandleForReading.fileDescriptor, events: Int16(POLLIN), revents: 0)
        guard poll(&descriptor, 1, 2000) > 0 else { process.terminate(); throw ConfigurationError.invalid("MCP waited for stdin EOF") }
        let firstResponse = output.fileHandleForReading.availableData
        for request in requests.dropFirst() {
            var bytes = try JSONSerialization.data(withJSONObject: request); bytes.append(10); try input.fileHandleForWriting.write(contentsOf: bytes)
        }
        try input.fileHandleForWriting.close()
        let deadline = Date().addingTimeInterval(8)
        while process.isRunning && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        guard !process.isRunning else { process.terminate(); throw ConfigurationError.invalid("MCP helper timeout") }
        let responses = firstResponse + (try output.fileHandleForReading.readToEnd() ?? Data())
        let objects = try responses.split(separator: 10).map { try JSONSerialization.jsonObject(with: Data($0)) as! [String: Any] }
        try require(process.terminationStatus == 0 && objects.count == 5, "MCP stdio exchange failed")
        let toolResult = objects[3]["result"] as? [String: Any]
        try require(toolResult?["isError"] as? Bool == false, "MCP tool failed")
        try require((objects[4]["result"] as? [String: Any])?["isError"] as? Bool == false, "MCP watch tool failed")
        try require(!String(decoding: responses, as: UTF8.self).contains("Hidden SSH"), "Private tab leaked")
        bridge.allowed.remove(session.id)
        do { _ = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString]); throw ConfigurationError.invalid("Revocation failed") }
        catch { try require(error.localizedDescription != "Revocation failed", "Revoked tab readable") }
        let language = LanguagePreferences.shared, original = LanguagePreferences.shared.selection
        defer { language.selection = original }
        func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
        func snapshotChooser(_ view: NSView, name: String) throws {
            guard let directory = ProcessInfo.processInfo.environment["MYTERM_CHECK_SNAPSHOTS"],
                  let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: bitmap)
            if let data = bitmap.representation(using: .png, properties: [:]) {
                try data.write(to: URL(fileURLWithPath: directory).appendingPathComponent(name + ".png"))
            }
        }
        for locale in [InterfaceLanguage.english, .chinese] {
            language.selection = locale; bridge.connection.proxyMode = .socks5
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 940, height: 620), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            let navigation = CodexSettingsNavigation()
            let view = NSHostingView(rootView: CodexSettingsView(workspace: workspace, bridge: bridge, navigation: navigation))
            window.contentView = view; window.orderFront(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); view.layoutSubtreeIfNeeded()
            guard let scroll = descendants(view).compactMap({ $0 as? NSScrollView }).first, let document = scroll.documentView else { throw ConfigurationError.invalid("Missing Codex settings scrollbar") }
            try require(document.frame.width <= scroll.contentSize.width + 1, "Codex settings overflow horizontally or fail to scroll")
            let categories = descendants(view).compactMap { $0 as? SettingsNativeTab }
            try require(categories.count == 3, "Codex sidebar must contain three categories")
            let frames = categories.map { $0.convert($0.bounds, to: view) }.sorted { $0.minY < $1.minY }
            try require(frames.allSatisfy { view.bounds.contains($0) } && abs(frames[0].minX - frames[1].minX) < 1 && frames[0].maxY <= frames[1].minY, "Codex categories are not vertically arranged")
            try require(categories.contains(where: { $0.title == L10n.text("Codex 配置") }) && categories.contains(where: { $0.title == L10n.text("SSH 会话接入") }), "Codex sidebar language")
            try snapshotChooser(view, name: "codex-settings-" + locale.rawValue)
            guard let sshCategory = categories.first(where: { $0.identifier?.rawValue == "codex.settings.ssh" }) else { throw ConfigurationError.invalid("Missing SSH category") }
            let point = sshCategory.convert(NSPoint(x: sshCategory.bounds.midX, y: sshCategory.bounds.midY), to: nil)
            let now = ProcessInfo.processInfo.systemUptime
            NSApp.postEvent(NSEvent.mouseEvent(with: .leftMouseUp, location: point, modifierFlags: [], timestamp: now + 0.01, windowNumber: window.windowNumber, context: nil, eventNumber: 2, clickCount: 1, pressure: 0)!, atStart: true)
            window.sendEvent(NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: now, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!)
            try require(navigation.page == 1, "Codex sidebar click did not change page")
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); view.layoutSubtreeIfNeeded()
            try require(document.frame.width <= scroll.contentSize.width + 1, "SSH access page overflow")
            language.selection = locale == .english ? .chinese : .english
            RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            try require(navigation.page == 1, "Language change reset Codex settings section")
            language.selection = locale; navigation.page = 0
            guard let localCategory = categories.first(where: { $0.identifier?.rawValue == "codex.settings.local" }) else { throw ConfigurationError.invalid("Missing Local Work category") }
            localCategory.performClick(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            try require(navigation.page == 2 && localCategory.title == L10n.text("本地工作"), "Local category selection/localization failed")
            view.layoutSubtreeIfNeeded()
            guard let localScroll = descendants(view).compactMap({ $0 as? NSScrollView }).first, let localDocument = localScroll.documentView else { throw ConfigurationError.invalid("Local work lacks scrollbar") }
            try require(localDocument.frame.width <= localScroll.contentSize.width + 1, "Local work overflows horizontally")
            try snapshotChooser(view, name: "codex-local-settings-" + locale.rawValue)
            let chooserSelection = CodexChooserState()
            var clusterCatalog = CodexClusterCatalog()
            let fixtureCluster = try clusterCatalog.addCluster("Cluster UI fixture")
            let fixtureThread = UUID().uuidString
            clusterCatalog.conversations.append(.init(id: fixtureThread, clusterID: fixtureCluster.id,
                title: "Operations / 日常运维", lastOpened: Date()))
            try clusterCatalog.save(to: workspace.credentialStore.directory.deletingLastPathComponent().appendingPathComponent("codex-clusters.json"))
            let defaultSelection = CodexChooserState()
            window.contentView = NSHostingView(rootView: CodexSessionChooser(workspace: workspace, bridge: bridge, selection: defaultSelection))
            RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            let defaultCatalog = try CodexClusterCatalog.load(from: workspace.credentialStore.directory.deletingLastPathComponent().appendingPathComponent("codex-clusters.json"))
            try require(defaultSelection.clusterID == nil && defaultCatalog.clusters == clusterCatalog.clusters, "Chooser required or created a default folder")
            try require(!defaultSelection.resume, "Default project unexpectedly resumed an old conversation")
            let chooser = NSHostingView(rootView: CodexSessionChooser(workspace: workspace, bridge: bridge, selection: chooserSelection))
            window.contentView = chooser
            window.setContentSize(NSSize(width: 640, height: 480))
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); chooser.layoutSubtreeIfNeeded()
            try require(chooserSelection.execute, "Chooser did not enable execution by default")
            chooserSelection.execute = false
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            try require(!chooserSelection.execute, "Chooser did not preserve read-only selection")
            // No caller-provided locale: sheets must follow the app language themselves.
            try snapshotChooser(chooser, name: "codex-chooser-" + locale.rawValue)
            language.selection = locale == .english ? .chinese : .english
            RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            try snapshotChooser(chooser, name: "codex-chooser-switched-from-" + locale.rawValue)
            language.selection = locale
            chooserSelection.execute = true
            chooserSelection.selectConversation(fixtureThread)
            chooserSelection.allConversations = true
            chooserSelection.executionExpanded = true
            chooserSelection.includeHistory = true // Exercise the longest form, including optional history limits.
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); chooser.layoutSubtreeIfNeeded()
            guard let chooserScroll = descendants(chooser).compactMap({ $0 as? NSScrollView }).first, let chooserDoc = chooserScroll.documentView else { throw ConfigurationError.invalid("Session chooser missing scrollable list") }
            try require(chooserDoc.frame.width <= chooserScroll.contentSize.width + 1 && chooserDoc.frame.height > chooserScroll.contentSize.height, "Expanded authorization limits do not fit/scroll")
            for size in [NSSize(width: 640, height: 480), NSSize(width: 800, height: 700)] {
                window.setContentSize(size)
                RunLoop.main.run(until: Date().addingTimeInterval(0.15)); chooser.layoutSubtreeIfNeeded()
                guard let actions = descendants(chooser).compactMap({ $0 as? CodexLaunchActionRow }).first else {
                    throw ConfigurationError.invalid("Missing launch action row")
                }
                try require(actions.cancelButton.keyEquivalent == "\u{1b}" && actions.launchButton.keyEquivalent == "\r", "Dialog keyboard shortcuts lost")
                chooserSelection.selected = session.id
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                try require(actions.launchButton.isEnabled, "Explicit SSH and conversation selection did not enable launch")
                var cancelled = false, launched = false
                let originalCancel = actions.onCancel, originalLaunch = actions.onLaunch
                actions.onCancel = { cancelled = true }; actions.onLaunch = { launched = true }
                actions.cancelButton.performClick(nil); actions.launchButton.performClick(nil)
                actions.onCancel = originalCancel; actions.onLaunch = originalLaunch
                try require(cancelled && launched, "Native dialog actions did not dispatch")
                let buttons = descendants(chooser).compactMap { $0 as? NSButton }
                for id in ["codex.chooser.cancel", "codex.chooser.start"] {
                    guard let button = buttons.first(where: { $0.identifier?.rawValue == id }) else {
                        throw ConfigurationError.invalid("Missing chooser footer button: " + id)
                    }
                    let frame = button.convert(button.bounds, to: chooser)
                    try require(chooser.bounds.contains(frame) && frame.width > 20 && frame.height > 15,
                                "Chooser footer button clipped: " + id)
                    try require(button.enclosingScrollView == nil, "Chooser action scrolls with form")
                    try require(button.title == L10n.text(id.hasSuffix("cancel") ? "取消" : "继续对话"), "Stale chooser action translation")
                }
                try snapshotChooser(chooser, name: "codex-chooser-expanded-" + locale.rawValue + "-" + String(Int(size.width)))
            }

        }
        let execServer = Server(host: "localhost")
        let execContext = try SSHLaunchContext(server: execServer)
        let execSession = TerminalSession(label: "Execution fixture", executable: "/usr/bin/ssh", arguments: [], server: execServer, context: execContext)
        workspace.sessions.append(execSession); execSession.isRunning = true
        bridge.allowed.insert(execSession.id)
        func deniedExecution() throws {
            do { _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd"]); throw ConfigurationError.invalid("execution unexpectedly allowed") }
            catch { try require(error.localizedDescription != "execution unexpectedly allowed", "Read-only execution gate failed") }
        }
        try deniedExecution()
        let readonlyPlan = try bridge.read("propose_plan", arguments: ["session_id": execSession.id.uuidString, "plan": "Read-only plan without execution authorization."])
        try require(readonlyPlan["state"] as? String == "not_required" && bridge.executionGrants.isEmpty && bridge.executionRecords.isEmpty, "Plan display required or granted execution authorization")
        try deniedExecution()
        try require(CodexChooserState().execute && bridge.alwaysAllowedExecution.isEmpty, "Execution default must retain per-command approval")
        // A placeholder path permits authorization; real ssh must fail closed when it cannot multiplex.
        FileManager.default.createFile(atPath: execContext.controlPath, contents: Data())
        let windowsBeforeGrant = NSApp.windows.count
        try bridge.grantExecution(execSession.id)
        try require(NSApp.windows.count == windowsBeforeGrant, "Execution grant opened a popup")
        try deniedExecution() // A malformed command request must not execute.
        let plan = try bridge.read("propose_plan", arguments: ["session_id": execSession.id.uuidString, "plan": "Check fixture output; make no changes."])
        try deniedExecution()
        try require(plan["state"] as? String == "not_required" && bridge.executionRecords.isEmpty, "Plan incorrectly requested confirmation")
        let multilineCommand = "printf fixture\nfor item in one two; do\n\tprintf '%s\\n' \"$item\"\ndone"
        let pending = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": multilineCommand, "reason": "Verify output capture"] )
        try require(pending["state"] as? String == "awaiting_approval", "Arbitrary shell command bypassed confirmation")
        let record = bridge.executionRecords.last!
        try require(record.command == multilineCommand, "Approval changed or truncated the multiline script")
        try require(NSApp.windows.count == windowsBeforeGrant, "Pending plan or command opened a popup")
        do {
            let inlineWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 240), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            inlineWindow.isReleasedWhenClosed = false
            let inline = NSHostingView(rootView: CodexInlineExecutionView(bridge: bridge, sessionID: execSession.id))
            inlineWindow.contentView = inline; inlineWindow.orderFront(nil)
            defer { inlineWindow.close() }
            func renderedText() throws -> String {
                guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(inline.bounds.width * 3), pixelsHigh: Int(inline.bounds.height * 3), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else {
                    throw ConfigurationError.invalid("Inline snapshot missing")
                }
                bitmap.size = inline.bounds.size
                inline.cacheDisplay(in: inline.bounds, to: bitmap)
                guard let image = bitmap.cgImage else { throw ConfigurationError.invalid("Inline image missing") }
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["en-US", "zh-Hans"]
                try VNImageRequestHandler(cgImage: image).perform([request])
                return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
            }
            for locale in [InterfaceLanguage.english, .chinese, .english] {
                language.selection = locale
                RunLoop.main.run(until: Date().addingTimeInterval(0.2)); inline.layoutSubtreeIfNeeded()
                if locale == .english {
                    let visibleLabels = try renderedText()
                    for key in ["继续授权", "单次允许", "始终允许", "拒绝"] {
                        try require(L10n.text(key) != key && visibleLabels.contains(L10n.text(key)),
                                    "Inline button did not switch to English: \(key); rendered=\(visibleLabels)")
                        try require(!visibleLabels.contains(key), "Inline button retained Chinese: \(key)")
                    }
                }
                guard let details = descendants(inline).compactMap({ $0 as? NSButton }).first(where: { $0.identifier?.rawValue == "codex.execution.details" }) else {
                    throw ConfigurationError.invalid("Inline approval missing command details button")
                }
                try require(details.title == L10n.text("查看详情"), "Stale command details translation")
                details.performClick(nil)
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                let presented = NSApp.windows.filter(\.isVisible).compactMap(\.contentView).flatMap(descendants)
                guard let script = presented.compactMap({ $0 as? NSTextView }).first(where: { $0.identifier?.rawValue == "codex.execution.command-script" }),
                      let scroller = script.enclosingScrollView else { throw ConfigurationError.invalid("Command details did not open a scrollable full script") }
                try require(script.string == multilineCommand && !script.isEditable && script.isSelectable && scroller.hasVerticalScroller,
                            "Command details changed the approved script or lost selectable scrolling")
                try require(scroller.window?.frame.contains(scroller.convert(scroller.bounds, to: nil).offsetBy(dx: scroller.window!.frame.minX, dy: scroller.window!.frame.minY)) == true,
                            "Command details scrollbar was clipped")
                details.performClick(nil)
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                try require(inline.fittingSize.width <= 801 && inline.fittingSize.height <= 180, "Inline controls wrapped or exceeded compact height: \(inline.fittingSize) bounds=\(inline.bounds)")
                try require(record.state == "awaiting_approval" && record.process == nil, "Displaying inline approval executed command")
            }
        }
        bridge.revokeExecution(execSession.id)
        try require(bridge.executionGrants[execSession.id] == nil, "Revocation retained execution permission")
        bridge.approveExecution(record)
        try require(record.process == nil && record.state == "rejected", "Stale approval executed after revocation")
        try bridge.grantExecution(execSession.id)
        _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Check directory"])
        let automatic = bridge.executionRecords.last!
        try require(automatic.process == nil && automatic.state == "awaiting_approval", "Diagnostic command bypassed explicit confirmation")
        bridge.approveExecution(automatic)
        let execDeadline = Date().addingTimeInterval(5)
        while (try automatic.snapshot()["state"] as? String) == "running" && Date() < execDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require((try automatic.snapshot()["exit_code"] as? Int32) == 255, "Missing mux connection did not fail closed")
        automatic.process = try CodexCommandProcess(executable: "/bin/bash", arguments: ["--noprofile", "--norc", "-c", "printf '%06000d' 0; printf END >&2"])
        automatic.deliveredOffset = 0
        let pageDeadline = Date().addingTimeInterval(3)
        while (try automatic.snapshot()["state"] as? String) == "running" && Date() < pageDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        do { _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Next step"]); throw ConfigurationError.invalid("Unread output bypass") }
        catch { try require(error.localizedDescription.contains("Read ALL"), "Next command did not require complete output") }
        do { _ = try bridge.read("command_status", arguments: ["session_id": execSession.id.uuidString, "job_id": automatic.id.uuidString, "offset": 4096]); throw ConfigurationError.invalid("Skipped output") }
        catch { try require(error.localizedDescription.contains("Cannot skip"), "Output cursor allowed skipping pages") }
        var offset = 0, fullOutput = "", allDelivered = false
        repeat {
            let page = try bridge.read("command_status", arguments: ["session_id": execSession.id.uuidString, "job_id": automatic.id.uuidString, "offset": offset])
            fullOutput += page["output"] as? String ?? ""
            offset = page["next_offset"] as! Int; allDelivered = page["all_output_delivered"] as? Bool == true
        } while !allDelivered && offset < 7000
        try require(fullOutput.utf8.count == 6003 && fullOutput.hasSuffix("END"), "Paginated command output lost content")
        let previousState = automatic.state
        automatic.state = "awaiting_approval"
        for locale in [InterfaceLanguage.english, .chinese] {
            language.selection = locale
            let checkWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 360), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            checkWindow.isReleasedWhenClosed = false
            let executionView = NSHostingView(rootView: CodexExecutionBar(bridge: bridge, sessionID: execSession.id))
            checkWindow.contentView = executionView; checkWindow.orderFront(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); executionView.layoutSubtreeIfNeeded()
            guard let scroll = descendants(executionView).compactMap({ $0 as? NSScrollView }).first, let document = scroll.documentView else { throw ConfigurationError.invalid("Execution view missing scrollbar") }
            try require(document.frame.width > scroll.contentSize.width && executionView.frame.width <= 541, "Narrow execution bar did not scroll horizontally")
            checkWindow.setContentSize(NSSize(width: 1400, height: 360))
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); executionView.layoutSubtreeIfNeeded()
            try require(abs(document.frame.width - scroll.contentSize.width) < 2, "Wide execution bar did not fill its viewport")
            try snapshotChooser(executionView, name: "codex-execution-wide-" + locale.rawValue)
            checkWindow.close()
        }
        automatic.state = previousState
        automatic.process = try CodexCommandProcess(executable: "/usr/bin/yes", arguments: ["bounded-output"], timeout: 0.1)
        automatic.deliveredOffset = 0
        let truncateDeadline = Date().addingTimeInterval(3)
        while (try automatic.snapshot()["state"] as? String) == "running" && Date() < truncateDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        do { _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Next step"]); throw ConfigurationError.invalid("Incomplete output bypass") }
        catch { try require(error.localizedDescription.contains("incomplete"), "Incomplete output did not stop automatic progression") }
        automatic.process = try CodexCommandProcess(executable: "/bin/sleep", arguments: ["5"], timeout: 0.05)
        automatic.deliveredOffset = 0
        let timeoutDeadline = Date().addingTimeInterval(2)
        while (try automatic.snapshot()["state"] as? String) == "running" && Date() < timeoutDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        let timedOut = try bridge.read("command_status", arguments: ["session_id": execSession.id.uuidString, "job_id": automatic.id.uuidString])
        try require(timedOut["incomplete"] as? Bool == true && timedOut["all_output_delivered"] as? Bool == false, "Timeout reported complete command output")
        execSession.isRunning = false
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        try require(bridge.executionGrants.isEmpty, "Disconnect retained execution authorization")
        try deniedExecution()
        let disconnectedPlan = try bridge.read("propose_plan", arguments: ["session_id": execSession.id.uuidString, "plan": "Explain diagnostics while the SSH execution channel is disconnected."])
        try require(disconnectedPlan["state"] as? String == "not_required", "Disconnected execution blocked plan display")
        execSession.isRunning = true
        try bridge.grantExecution(execSession.id, limits: CodexExecutionLimits(minutes: 120, commands: 1))
        try require((bridge.executionGrants[execSession.id]?.timeIntervalSinceNow ?? 0) > 7190, "Custom duration ignored")
        _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Budget fixture"])
        bridge.cancelExecution(bridge.executionRecords.last!)
        try require(bridge.remainingExecutionCommands(execSession.id) == 0, "Custom command budget ignored")
        do { _ = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Budget exceeded"]); throw ConfigurationError.invalid("Budget bypass") }
        catch { try require(error.localizedDescription.contains("budget exhausted"), "Budget exhaustion did not explain renewal") }
        bridge.revokeExecution(execSession.id)
        bridge.renewExecution(execSession.id)
        try require(bridge.executionGrants[execSession.id] != nil, "Existing tab could not renew execution access")
        try require(bridge.remainingExecutionCommands(execSession.id) == 1 && bridge.limitsForExecution(execSession.id).minutes == 120, "Renewal did not retain custom limits or reset budget")
        bridge.revokeExecution(execSession.id)
        try deniedExecution()
        bridge.pollExecution()
        try require(!bridge.executionPollingActive, "Idle execution timer retained after revocation")
        var idleRefreshes = 0
        let idleSubscription = bridge.objectWillChange.sink { idleRefreshes += 1 }
        let idleStart = Date()
        for _ in 0..<1000 { bridge.pollExecution() }
        try require(idleRefreshes == 0, "Unchanged execution history continuously invalidated UI")
        print("PASS: 1000 unchanged execution polls: \(Date().timeIntervalSince(idleStart))s, zero UI invalidations")
        idleSubscription.cancel()
        bridge.renewExecution(execSession.id)
        try require(bridge.executionPollingActive, "Renewal did not restart expiry checks")
        bridge.pollExecution()
        var activeRefreshes = 0
        let activeSubscription = bridge.objectWillChange.sink { activeRefreshes += 1 }
        for _ in 0..<1000 { bridge.pollExecution() }
        try require(activeRefreshes == 0, "Unchanged authorization continuously invalidated UI")
        activeSubscription.cancel()
        bridge.revokeExecution(execSession.id)

        try bridge.grantExecution(execSession.id, limits: CodexExecutionLimits(minutes: 60, commands: 10))
        try require(!bridge.alwaysAllowedExecution.contains(execSession.id), "Execution did not default to per-command approval")
        func submitModeFixture() throws -> CodexExecutionRecord {
            let modeResponse = try bridge.read("execute_command", arguments: ["session_id": execSession.id.uuidString, "command": "pwd", "reason": "Approval mode regression"])
            let modeMetadata = modeResponse["execution_authorization"] as? [String: Any]
            try require(modeMetadata?["active"] as? Bool == true && modeMetadata?["approval_mode"] as? String == (bridge.alwaysAllowedExecution.contains(execSession.id) ? "session_always_allow" : "per_command"), "MCP did not report current UI authorization")
            return bridge.executionRecords.last!
        }
        func finishModeFixture(_ record: CodexExecutionRecord) throws {
            let deadline = Date().addingTimeInterval(3)
            while record.process?.progress.state == "running" && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
            let result = try bridge.read("command_status", arguments: ["session_id": execSession.id.uuidString, "job_id": record.id.uuidString])
            try require(result["all_output_delivered"] as? Bool == true, "Mode fixture did not finish/deliver output")
        }
        let once = try submitModeFixture()
        try require(once.process == nil && once.state == "awaiting_approval", "Once mode automatically ran command")
        bridge.approveExecution(once)
        try require(!bridge.alwaysAllowedExecution.contains(execSession.id), "Allow once enabled persistent permission")
        try finishModeFixture(once)
        bridge.setAlwaysAllowExecution(execSession.id, enabled: true)
        try require(!bridge.alwaysAllowedExecution.contains(session.id), "Approval mode crossed SSH sessions")
        let auto = try submitModeFixture()
        try require(auto.process != nil, "Always allow did not start command")
        bridge.setAlwaysAllowExecution(execSession.id, enabled: false)
        try finishModeFixture(auto)
        let pendingMode = try submitModeFixture()
        try require(pendingMode.process == nil && pendingMode.state == "awaiting_approval", "Switching back failed to restore confirmation")
        bridge.setAlwaysAllowExecution(execSession.id, enabled: true)
        try require(pendingMode.process != nil, "Always allow did not approve currently pending command")
        try finishModeFixture(pendingMode)
        bridge.revokeExecution(execSession.id)
        try require(!bridge.alwaysAllowedExecution.contains(execSession.id), "Revocation retained Always allow")
        bridge.setAlwaysAllowExecution(execSession.id, enabled: true)
        try require(!bridge.alwaysAllowedExecution.contains(execSession.id), "Mode switch granted execution without authorization")
        bridge.renewExecution(execSession.id)
        try require(bridge.alwaysAllowedExecution.contains(execSession.id), "Renewal lost the selected approval mode")
        bridge.revokeExecution(execSession.id)
        try CodexExecutionConfigurationCheck.run(bridge: bridge, sessionID: execSession.id)
        try CodexUploadBridgeCheck.run(bridge: bridge, session: execSession)
        try CodexAssociationCheck.run(bridge: bridge, session: execSession, descriptorURL: root.appendingPathComponent("bridge.json"))
        print("PASS: allow once, session Always allow, live switching, session isolation and revocation reset")

        print("PASS: Codex execution selected by default, exact-command approval, revocation, stale approval, mux-only failure and disconnect")
        let launchWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 940, height: 620), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        launchWindow.isReleasedWhenClosed = false
        var didCloseAfterLaunch = false
        launchWindow.contentView = NSHostingView(rootView: CodexSettingsView(workspace: workspace, bridge: bridge, onStarted: { didCloseAfterLaunch = true; launchWindow.close() }))
        launchWindow.orderFront(nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        bridge.connection.proxyMode = .inherited
        let generation = bridge.launchGeneration
        bridge.launch(sessionID: session.id, checkSavedLogin: false)
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        try require(bridge.launchGeneration == generation + 1 && didCloseAfterLaunch && !launchWindow.isVisible, "Successful launch did not dismiss integration window")
        try require(workspace.selected?.codexTargetSessionID == session.id, "Codex launch lost selected SSH target")
        let reconnected = TerminalSession(label: "Reconnected SSH", executable: "/bin/bash", arguments: [], server: session.server)
        workspace.sessions.append(reconnected)
        let resumedThread = UUID().uuidString
        let resumedConversation = CodexConversationLaunch(threadID: resumedThread, directory: root.path, label: "Codex · Restored", isNew: false)
        bridge.launch(sessionID: reconnected.id, checkSavedLogin: false, conversation: resumedConversation)
        guard let resumedTab = workspace.selected else { throw ConfigurationError.invalid("Resume tab missing") }
        let association = bridge.executionID(for: reconnected.id, tab: resumedTab.id)
        try require(Array(resumedTab.arguments.suffix(2)) == ["resume", resumedThread] && !resumedTab.arguments.contains("--all"), "Resume lost explicit thread identity or reopened the removed picker")
        let rebound = try bridge.read("list_sessions", arguments: [:], client: association.uuidString)
        let targets = rebound["sessions"] as? [[String: Any]] ?? []
        try require(targets.count == 1 && targets.first?["id"] as? String == reconnected.id.uuidString, "Resume exposed the old SSH binding")
        let instructions = rebound["connection_instructions"] as? String ?? ""
        try require(instructions.contains(CodexCommandPolicy.origin) && instructions.contains("Do not execute commands or change files."), "Resume lost current read-only policy")
        try require(instructions.contains(reconnected.id.uuidString) && !instructions.contains(session.id.uuidString), "Resume context has stale SSH UUID")
        try require(instructions.contains("subsequent commands") && bridge.executionGrants[association] == nil, "Resume inherited old history/authorization")
        do {
            _ = try bridge.read("read_output", arguments: ["session_id": session.id.uuidString], client: association.uuidString)
            throw ConfigurationError.invalid("Old UUID accepted after resume")
        } catch { try require(error.localizedDescription.contains("list_sessions"), "Old UUID did not direct rediscovery") }
        bridge.releaseExecution(reconnected.id, tab: resumedTab.id)
        do {
            _ = try bridge.read("list_sessions", arguments: [:], client: association.uuidString)
            throw ConfigurationError.invalid("Closed resume association retained access")
        } catch { try require(error.localizedDescription.contains("association is closed"), "Resume cleanup failed") }
        let clusterThread = UUID().uuidString
        let clusterLaunch = CodexConversationLaunch(threadID: clusterThread, directory: root.path,
            label: "Codex · Cluster · Operations", isNew: true)
        bridge.launch(sessionID: reconnected.id, checkSavedLogin: false, conversation: clusterLaunch)
        guard let clusterTab = workspace.selected else { throw ConfigurationError.invalid("Cluster launch missing") }
        try require(clusterTab.codexThreadID == clusterThread && clusterTab.label == clusterLaunch.label && clusterTab.directory == root.path,
                    "Cluster label, identity or project directory lost")
        try require(clusterTab.arguments.contains(clusterThread) && clusterTab.arguments.last?.contains(reconnected.id.uuidString) == true,
                    "New named thread did not receive fresh SSH bootstrap")
        let tabCount = workspace.sessions.count
        bridge.launch(sessionID: session.id, checkSavedLogin: false, conversation: clusterLaunch)
        try require(workspace.sessions.count == tabCount && bridge.message.contains("另一个标签"), "Same conversation opened with two SSH bindings")
        workspace.close(clusterTab)
        let continued = CodexConversationLaunch(threadID: clusterThread, directory: root.path, label: clusterLaunch.label, isNew: false)
        bridge.launch(sessionID: session.id, checkSavedLogin: false, conversation: continued)
        guard let continuedTab = workspace.selected else { throw ConfigurationError.invalid("Cluster resume missing") }
        try require(Array(continuedTab.arguments.suffix(2)) == ["resume", clusterThread], "Cluster resume replayed initial prompt")
        let currentAssociation = bridge.executionID(for: session.id, tab: continuedTab.id)
        let currentBinding = try bridge.read("list_sessions", arguments: [:], client: currentAssociation.uuidString)
        try require((currentBinding["connection_instructions"] as? String)?.contains(session.id.uuidString) == true,
                    "Cluster resume did not bind current SSH")
        workspace.close(continuedTab)
        let managedRoot = root.appendingPathComponent("managed-catalog")
        let management = CodexClusterModel(root: managedRoot)
        let managedID = management.add("Managed fixture")!
        let originalDirectory = management.directory(for: managedID)!
        try FileManager.default.createDirectory(at: originalDirectory, withIntermediateDirectories: true)
        let sentinel = originalDirectory.appendingPathComponent("keep.txt")
        try Data("keep".utf8).write(to: sentinel)
        management.setProjectsDirectory(root)
        try require(management.directory(for: managedID)?.path == originalDirectory.path, "Default path change moved old cluster")
        let newerID = management.add("Custom location")!
        try require(management.directory(for: newerID)?.deletingLastPathComponent().path == root.path, "Custom cluster location ignored")
        let reloadedManagement = CodexClusterModel(root: managedRoot)
        try require(reloadedManagement.projectsDirectory.path == root.path, "Custom location not persisted")
        try require(management.removeCluster(managedID, openThreads: []), "Cluster removal failed")
        try require(FileManager.default.fileExists(atPath: sentinel.path), "Cluster removal deleted project files")
        try require(!CodexClusterModel(root: managedRoot).catalog.clusters.contains { $0.id == managedID }, "Removed cluster reappeared")
        print("PASS: local cluster removal preserves files; custom directory and original paths persist")
        try CodexClusterRefreshCheck.run(root: root, bridge: bridge)
        let cancelledModel = CodexClusterModel(root: root.appendingPathComponent("cancelled-cluster"))
        let cancelledCluster = cancelledModel.add("Cancelled fixture")!
        cancelledModel.cancelLaunch()
        var cancelledOpened = false
        cancelledModel.prepare(clusterID: cancelledCluster, conversationID: nil, title: "Must not start", serverID: nil, bridge: bridge) { _ in cancelledOpened = true }
        try require(!cancelledModel.busy && !cancelledOpened && cancelledModel.catalog.conversations.isEmpty, "Cancelled preparation launched a thread")
        print("PASS: named cluster launch/resume, fresh SSH binding, duplicate-tab rejection and cancelled preparation")
        print("PASS: explicit thread resume without legacy picker, fresh SSH UUID and context, old UUID rejection, read-only grant and association cleanup")
        bridge.allowed.remove(hidden.id)
        let beforeFailedLaunch = workspace.sessions.count
        bridge.launch(sessionID: hidden.id, execute: true, checkSavedLogin: false)
        try require(workspace.sessions.count == beforeFailedLaunch && !bridge.allowed.contains(hidden.id), "Failed execution startup leaked read authorization")
        let ownerA = TerminalSession(label: "Analysis A", executable: "/bin/false", arguments: [], retainOnExit: true)
        let ownerB = TerminalSession(label: "Analysis B", executable: "/bin/false", arguments: [], retainOnExit: true)
        for owner in [ownerA, ownerB] {
            owner.codexExecutionBridge = bridge; owner.codexTargetSessionID = hidden.id
            workspace.sessions.append(owner)
        }
        bridge.allowed.insert(hidden.id)
        workspace.close(ownerA)
        try require(bridge.allowed.contains(hidden.id), "Closing one analysis tab revoked another owner's read access")
        workspace.close(ownerB)
        try require(!bridge.allowed.contains(hidden.id), "Last analysis tab left SSH read access authorized")
        bridge.stop()
        try require(!FileManager.default.fileExists(atPath: root.appendingPathComponent("bridge.json").path) && bridge.allowed.isEmpty, "Disable did not revoke discovery")
        let beforeLoginTabs = workspace.sessions.count
        bridge.connection.proxyMode = .inherited
        bridge.launch(login: true, checkSavedLogin: false)
        try require(workspace.sessions.count == beforeLoginTabs + 1 && !bridge.enabled && bridge.allowed.isEmpty, "Login requires or enables SSH access")
        workspace.selected?.stop()
        print("PASS: Codex MCP stdio + authenticated IPC, per-tab consent/revocation, history/alternate screen, incremental output, retired monitoring compatibility, limits and bilingual settings/chooser")
    }
}


extension CodexBridgeCheck {
    // Run in a separate app process with a free main queue: SwiftTerm delivers
    // PTY data/exit events on that queue, so a nested synchronous check cannot
    // exercise this lifecycle faithfully.
    static func runLoginLifecycle() {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("myterm-login-\(UUID())")
        let workspace = Workspace(applicationSupportDirectory: root)
        let bridge = CodexBridge(workspace: workspace, descriptor: root.appendingPathComponent("bridge.json"), persist: false)
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let executable = root.appendingPathComponent("fake-codex")
            try """
            #!/bin/bash
            marker="$(dirname "$0")/signed-in"
            case "$*" in
              *"login status"*) test -f "$marker"; exit $? ;;
              *"login --device-auth"*) touch "$marker"; echo "Synthetic login completed"; exit 0 ;;
              *) echo "Synthetic analysis started"; exit 0 ;;
            esac
            """.write(to: executable, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
            bridge.connection.executable = executable.path
            let ssh = TerminalSession(label: "Synthetic SSH", executable: "/bin/bash", arguments: [], server: Server(host: "fixture.invalid"))
            workspace.sessions = [ssh]
            bridge.start()
            bridge.launch(sessionID: ssh.id)
            var phase = 0
            let deadline = Date().addingTimeInterval(8)
            Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
                func finish(_ error: String? = nil) {
                    timer.invalidate(); bridge.stop(); workspace.stopAll()
                    try? FileManager.default.removeItem(at: root)
                    if let error { fputs("FAIL: Codex login lifecycle: \(error)\n", stderr); exit(1) }
                    print("PASS: Codex real PTY login-to-analysis continuation, selected SSH target, default history off and retained exit results")
                    NSApp.terminate(nil)
                }
                if Date() > deadline { finish("Timed out at phase \(phase)"); return }
                switch phase {
                case 0 where workspace.sessions.count == 2:
                    guard workspace.sessions[1].arguments.contains("--device-auth") else { finish("Skipped required login"); return }
                    phase = 1; workspace.sessions[1].start()
                case 1 where workspace.sessions.count == 3:
                    guard workspace.sessions[2].arguments.last?.contains(ssh.id.uuidString) == true else { finish("Lost target"); return }
                    phase = 2; workspace.sessions[2].start()
                case 2 where workspace.sessions[2].status.contains("exit=0"):
                    guard workspace.sessions[1].status.contains("exit=0"), workspace.sessions.count == 3 else { finish("Did not retain login result"); return }
                    finish()
                default: break
                }
            }
        } catch {
            bridge.stop(); workspace.stopAll(); try? FileManager.default.removeItem(at: root)
            fputs("FAIL: Codex login lifecycle setup\n", stderr); exit(1)
        }
    }
}
