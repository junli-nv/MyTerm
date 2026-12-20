import AppKit
import SwiftUI

final class CodexSettingsController {
    private var window: NSWindow?
    func present(workspace: Workspace) {
        if window == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 680), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.collectionBehavior.insert(.moveToActiveSpace)
            window.isReleasedWhenClosed = false; window.contentMinSize = NSSize(width: 940, height: 620)
            window.contentView = NSHostingView(rootView: CodexSettingsView(workspace: workspace, bridge: workspace.codex, onStarted: { [weak self] in self?.window?.close() }))
            window.center(); self.window = window
        }
        window?.title = L10n.text("Codex 接入")
        window?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
}

final class CodexSettingsNavigation: ObservableObject {
    @Published var page = 0
}

struct CodexSettingsView: View {
    @ObservedObject var workspace: Workspace
    @ObservedObject var bridge: CodexBridge
    @ObservedObject var language = LanguagePreferences.shared
    @ObservedObject var theme = ThemePreferences.shared
    var onStarted: () -> Void
    @StateObject private var chooser = CodexChooserState()
    @StateObject private var navigation: CodexSettingsNavigation
    init(workspace: Workspace, bridge: CodexBridge, onStarted: @escaping () -> Void = {}, navigation: CodexSettingsNavigation = CodexSettingsNavigation()) {
        self.workspace = workspace; self.bridge = bridge; self.onStarted = onStarted
        _navigation = StateObject(wrappedValue: navigation)
    }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                SettingsNavigationButton(title: "Codex 配置", symbol: "slider.horizontal.3", identifier: "codex.settings.configuration", selected: navigation.page == 0) { navigation.page = 0 }
                    .frame(width: 184, height: 48)
                SettingsNavigationButton(title: "SSH 会话接入", symbol: "terminal", identifier: "codex.settings.ssh", selected: navigation.page == 1) { navigation.page = 1 }
                    .frame(width: 184, height: 48)
                SettingsNavigationButton(title: "本地工作", symbol: "desktopcomputer", identifier: "codex.settings.local", selected: navigation.page == 2) { navigation.page = 2 }
                    .frame(width: 184, height: 48)
                Spacer(minLength: 0)
            }.padding(12).frame(width: 208).background(Color(nsColor: .controlBackgroundColor))
            Divider()
            VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text(navigation.page == 0 ? "Codex 配置" : navigation.page == 1 ? "SSH 会话接入" : "本地工作")).font(.title2.bold())
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if navigation.page == 0 { codexConfiguration.disabled(bridge.busy) } else if navigation.page == 1 { sshConfiguration } else { CodexLocalWorkView(bridge: bridge) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
            }.scrollIndicators(.visible)
            if !bridge.message.isEmpty {
                Text(L10n.text(bridge.message)).font(.caption).fixedSize(horizontal: false, vertical: true)
            }
            }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity)
        }.frame(minWidth: 940, minHeight: 620).preferredColorScheme(theme.scheme)
            .sheet(isPresented: $chooser.presented) {
            CodexSessionChooser(workspace: workspace, bridge: bridge)
        }.environment(\.locale, language.locale)
            .onReceive(bridge.$launchGeneration.dropFirst()) { _ in onStarted() }
            .onAppear { bridge.refreshRegistration() }
            .onDisappear { bridge.proxyPassword = "" }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in bridge.proxyPassword = "" }
    }
    @ViewBuilder private var codexConfiguration: some View {
                Text("Codex CLI 与代理").font(.headline)
                TextField("Codex 可执行文件路径", text: $bridge.connection.executable)
                Picker("代理方式", selection: $bridge.connection.proxyMode) {
                    Text("继承启动环境").tag(MyTermCore.CodexProxyMode.inherited)
                    Text("HTTP").tag(MyTermCore.CodexProxyMode.http)
                    Text("SOCKS5").tag(MyTermCore.CodexProxyMode.socks5)
                }.pickerStyle(.segmented)
                if bridge.connection.proxyMode != .inherited {
                    TextField("代理地址", text: $bridge.connection.host)
                    TextField("代理端口", text: $bridge.connection.port)
                    TextField("代理用户名（可选）", text: $bridge.connection.username)
                    SecureField("代理密码（留空沿用已保存密码）", text: $bridge.proxyPassword)
                    HStack {
                        Button("测试代理 HTTPS 连接", action: bridge.testProxy)
                        Button("清除代理密码", action: bridge.clearProxyPassword)
                    }.disabled(bridge.busy)
                }
                HStack(alignment: .top) {
                    if bridge.testingProxy { ProgressView().controlSize(.small) }
                    Text("代理测试状态").fontWeight(.semibold)
                    Text(L10n.text(bridge.proxyTestStatus)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                }.accessibilityIdentifier("codex-proxy-status")
                Text("代理仅用于 MyTerm 启动的 Codex，与 SSH 代理独立。自定义代理会替换该进程的代理环境变量，不主动回退直连。浏览器或外部 IDE 的代理需单独设置。")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("保存连接设置") {
                        do { _ = try bridge.saveConnection(); bridge.message = "连接设置已保存，下次启动 Codex 生效。" }
                        catch { bridge.message = error.localizedDescription }
                    }
                }.disabled(bridge.busy)
                Divider()
                Text("Codex 账号").font(.headline)
                HStack {
                    Button("登录 Codex") { bridge.launch(login: true) }
                    Button("检查登录状态") { bridge.checkLogin() }
                    Button("重新登录 Codex") { bridge.launch(login: true, checkSavedLogin: false) }
                }.disabled(bridge.busy)
                HStack(alignment: .top) {
                    if bridge.checkingLogin { ProgressView().controlSize(.small) }
                    Text("登录状态").fontWeight(.semibold)
                    Text(L10n.text(bridge.loginStatus)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                }.accessibilityIdentifier("codex-login-status")
                Text("登录仅用于 Codex 账号，不开放任何 SSH 会话。登录信息保存在本机；启动分析时会自动检查，未登录则引导登录。")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Divider()
                Text("SSH MCP 接口").font(.headline)
                HStack {
                    Button("检查 SSH MCP 接口", action: bridge.checkMCP).disabled(bridge.checkingMCP)
                    if bridge.checkingMCP { ProgressView().controlSize(.small) }
                }
                Text(L10n.text(bridge.mcpStatus)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("codex-mcp-health-status")
                if let health = bridge.mcpHealth {
                    Text(MyTermCore.CodexDiagnosticSummary.explanation(health.result,
                        language: language.identifier == "en" ? .english : .chinese))
                        .font(.callout).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                }
                if !bridge.mcpDetail.isEmpty {
                    DisclosureGroup(L10n.text("技术详情")) {
                        Text(bridge.mcpDetail).font(.caption.monospaced()).textSelection(.enabled)
                    }
                }
                if let checked = bridge.mcpCheckedAt {
                    Text(L10n.text("最近检查：") + checked.formatted(date: .omitted, time: .standard)).font(.caption)
                }
                Text("实际检查本机辅助进程的初始化和工具发现，不读取 SSH 输出、不执行命令。通过不代表 Codex 客户端或 SSH 授权正常；间歇故障请使用终端诊断记录。")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
                Divider()
                Text("外部 Codex／IDE（可选）").font(.headline)
                Text("仅外部 Codex 或 IDE 需要注册 MCP；MyTerm 内的 Codex 标签会自动配置。外部客户端只能访问已授权的 SSH 会话。")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("配置外部 Codex 的 MyTerm MCP", action: bridge.configureExternal)
                    Button("刷新注册状态", action: bridge.refreshRegistration)
                    if bridge.checkingRegistration { ProgressView().controlSize(.small) }
                }.disabled(bridge.busy || bridge.checkingRegistration)
                Text(L10n.text(bridge.registrationStatus)).font(.callout.bold()).fixedSize(horizontal: false, vertical: true)
                if !bridge.registrationError.isEmpty {
                    Text("外部 MCP 注册失败：").foregroundStyle(.red)
                    Text(bridge.registrationError).font(.caption.monospaced()).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                }
                if !bridge.registrationPath.isEmpty {
                    Text(bridge.registrationPath).font(.caption.monospaced()).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                }
                if let checked = bridge.registrationCheckedAt {
                    Text(L10n.text("最近检查：") + checked.formatted(date: .omitted, time: .standard)).font(.caption).foregroundStyle(.secondary)
                }
                Text("注册后重启外部 Codex／IDE 生效。关闭关联的 Codex 标签或 SSH 标签即可结束相应访问。")
                    .font(.caption).foregroundStyle(.secondary)
    }
    @ViewBuilder private var sshConfiguration: some View {
        Text("选择已打开的 SSH 会话交给 Codex 分析。不会接入本地 Shell；默认启用命令执行，也可选择只读。审批方式由执行配置决定，可在会话中调整。")
            .fixedSize(horizontal: false, vertical: true)
                if let issue = bridge.configurationIssue {
                    Text("请先完成 Codex 配置。").foregroundStyle(.orange)
                    Text(L10n.text(issue)).fixedSize(horizontal: false, vertical: true)
                    Button("前往 Codex 配置") { navigation.page = 0 }
                }
                Divider()
                Text("SSH 会话分析").font(.headline)
                HStack {
                    Button("启动 Codex 标签") { chooser.presented = true }
                        .disabled(bridge.busy || bridge.configurationIssue != nil || !workspace.sessions.contains(where: { $0.server != nil }))
                }
                Text("启动时选择 SSH 会话、是否回溯已有输出和执行授权。确认后开启接入，成功创建分析标签后关闭本窗口；可再次打开此入口创建其他分析标签。")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
                if !workspace.sessions.contains(where: { $0.server != nil }) { Text("当前没有 SSH 标签。请先打开需要分析的会话。").font(.caption) }
                Divider()
                SSHExecutionDefaults(bridge: bridge)
                if !bridge.lastRead.isEmpty { Text(L10n.text("最近读取：") + bridge.lastRead).font(.caption) }
                Divider()
                Text("历史按设定范围分页读取；单页大小不限制总读取量。只能读取终端缓冲区仍保留的内容，达到行数或容量上限时明确提示截断。")
                    .font(.caption).foregroundStyle(.secondary)
    }
}

import MyTermCore


final class CodexChooserState: ObservableObject {
    @Published var inheritDefaults = true
    @Published var customLimits = CodexExecutionLimits()
    @Published var presented = false
    @Published var selected: UUID?
    @Published var includeHistory = false
    @Published var execute = true
    @Published var resume = false
    @Published var clusterID: UUID?
    @Published var allConversations = false
    @Published var newFolderID: UUID?
    @Published var conversationID: String?
    @Published var conversationTitle = ""
    @Published var managing = false
    @Published var search = ""
    @Published var managementSearch = "" { didSet { if oldValue != managementSearch { managementID = nil } } }
    @Published var managementSSH = "all" { didSet { if oldValue != managementSSH { managementID = nil } } }
    @Published var managementID: String?
    @Published var creating = false
    @Published var executionExpanded = false
    func showFolder(_ id: UUID?) {
        allConversations = false; clusterID = id; newFolderID = id
        beginNewConversation()
    }
    func beginNewConversation() { resume = false; conversationID = nil; newFolderID = allConversations ? nil : clusterID }
    func selectConversation(_ id: String) { conversationID = id; resume = true }
}

struct CodexHistoryLimits: View {
    @ObservedObject var bridge: CodexBridge
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("历史读取行数", selection: $bridge.historyRows) {
                ForEach([500, 1000, 2000, 5000, 10000], id: \.self) { Text(String($0)).tag($0) }
            }
            Picker("历史总容量上限", selection: $bridge.historyBytes) {
                Text("64 KB").tag(65536)
                Text("256 KB").tag(262144)
                Text("1 MB").tag(1048576)
            }
            Text("默认最近 2000 行、最多 256 KB，分页读取。读取范围越大，使用的模型额度越多。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
