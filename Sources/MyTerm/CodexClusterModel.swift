import Foundation
import SwiftUI
import MyTermCore

/// Main-thread catalog/UI state; blocking Codex metadata work runs off the UI thread.
final class CodexClusterModel: ObservableObject {
    @Published private(set) var catalog = CodexClusterCatalog()
    @Published private(set) var busy = false
    @Published var message = ""
    @Published private(set) var checks: [String: CodexConversationCheck] = [:]
    @Published private(set) var checkedAt: Date?
    private var refreshCancellation: Progress?
    private let root: URL
    private let index: URL
    private var loadFailed = false
    private(set) var cancelled = false
    func cancelLaunch() { cancelled = true; refreshCancellation?.cancel() }
    init(root: URL) {
        self.root = root; index = root.appendingPathComponent("codex-clusters.json")
        do { catalog = try CodexClusterCatalog.load(from: index) }
        catch { loadFailed = true; message = error.localizedDescription }
    }
    func add(_ name: String) -> UUID? {
        guard !loadFailed, !busy, !cancelled else { return nil }
        do {
            var next = try CodexClusterCatalog.load(from: index)
            let cluster = try next.addCluster(name)
            try next.save(to: index); catalog = next; message = ""
            return cluster.id
        } catch { message = error.localizedDescription; return nil }
    }
    func defaultCluster() -> UUID? {
        var id: UUID?
        let saved = update { id = try $0.ensureDefaultCluster().id }
        return saved ? id : nil
    }
    var defaultDirectory: URL { root.appendingPathComponent("CodexProjects") }
    var projectsDirectory: URL { catalog.projectsDirectory.map { URL(fileURLWithPath: $0) } ?? defaultDirectory }
    func directory(for id: UUID) -> URL? {
        catalog.clusters.first(where: { $0.id == id }).map { catalog.directoryURL(for: $0, defaultDirectory: defaultDirectory) }
    }
    @discardableResult
    private func update(allowCompletedLaunch: Bool = false, _ edit: (inout CodexClusterCatalog) throws -> Void) -> Bool {
        guard !busy, !loadFailed, (!cancelled || allowCompletedLaunch) else { return false }
        do {
            var next = try CodexClusterCatalog.load(from: index); try edit(&next)
            try next.save(to: index); catalog = next; message = ""; return true
        } catch { message = error.localizedDescription; return false }
    }
    func setProjectsDirectory(_ url: URL?) {
        if let url {
            var directory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &directory), directory.boolValue,
                  FileManager.default.isWritableFile(atPath: url.path) else {
                message = "请选择可写入的文件夹。"; return
            }
        }
        update { try $0.setProjectsDirectory(url?.standardizedFileURL.path, defaultDirectory: defaultDirectory) }
    }
    func removeConversation(_ id: String, openThreads: Set<String>) -> Bool {
        update { try $0.removeConversation(id, openThreads: openThreads) }
    }
    func removeCluster(_ id: UUID, openThreads: Set<String>) -> Bool {
        update { try $0.removeCluster(id, openThreads: openThreads, defaultDirectory: defaultDirectory) }
    }
    func moveConversation(_ id: String, to folder: UUID?) -> Bool {
        update { try $0.moveConversation(id, to: folder, defaultDirectory: defaultDirectory) }
    }
    func directory(for record: CodexClusterConversation) -> URL {
        catalog.conversationDirectory(record, defaultDirectory: defaultDirectory)
    }
    func renameCluster(_ id: UUID, name: String) {
        update { try $0.renameCluster(id, name: name) }
    }
    @discardableResult
    func recordSSH(_ binding: CodexSSHBinding, conversationID: String) -> Bool {
        update(allowCompletedLaunch: true) { try $0.recordSSH(binding, conversationID: conversationID) }
    }
    func renameConversation(_ id: String, name input: String, bridge: CodexBridge, completion: @escaping (String) -> Void = { _ in }) {
        guard !busy, !loadFailed, !cancelled, let record = catalog.conversations.first(where: { $0.id == id }) else { return }
        do {
            let name = try CodexClusterCatalog.validatedName(input), executable = try bridge.executable()
            var environment = try bridge.saveConnection()
            let relay = try bridge.socksRelay()
            if let relay { environment = try relay.environment(base: environment) }
            let directory = directory(for: record).path
            busy = true; message = "正在更新对话名称…"
            DispatchQueue.global(qos: .userInitiated).async { [self] in
                let result = Result {
                    let client = try CodexThreadClient(executable: executable, environment: environment)
                    defer { client.close(); withExtendedLifetime(relay) {} }
                    try client.rename(id, directory: directory, name: name)
                }
                RunLoop.main.perform { [self] in
                    busy = false
                    do {
                        try result.get()
                        // Persist a completed explicit rename even if its window closed meanwhile.
                        var next = try CodexClusterCatalog.load(from: index)
                        guard let i = next.conversations.firstIndex(where: { $0.id == id }) else { return }
                        next.conversations[i].title = name
                        try next.save(to: index); catalog = next
                        checks[id] = .available(name: name); message = ""; completion(name)
                    } catch {
                        checks[id] = (error as? CodexThreadRequestError)?.isMissingThread(id) == true ? .missing : .unverified(reason: error.localizedDescription)
                        message = error.localizedDescription
                    }
                }
            }
        } catch { message = error.localizedDescription }
    }
    /// Explicit, metadata-only refresh. A shared deadline bounds even a very large catalog.
    func refresh(clusterID: UUID? = nil, all: Bool = false, conversationID: String? = nil, recordIDs: Set<String>? = nil, bridge: CodexBridge) {
        guard !busy, !loadFailed, !cancelled else { return }
        let records = catalog.conversations.filter {
            if let recordIDs { return recordIDs.contains($0.id) }
            if let conversationID { return $0.id == conversationID }
            return all || $0.clusterID == clusterID
        }
        let directories = Dictionary(uniqueKeysWithValues: records.map { ($0.id, directory(for: $0).path) })
        guard !records.isEmpty else { return }
        do {
            let executable = try bridge.executable()
            var environment = try bridge.saveConnection()
            let relay = try bridge.socksRelay()
            if let relay { environment = try relay.environment(base: environment) }
            let cancellation = Progress(totalUnitCount: Int64(records.count))
            refreshCancellation = cancellation
            busy = true; message = "正在刷新对话元数据…"
            for record in records { checks.removeValue(forKey: record.id) }
            DispatchQueue.global(qos: .userInitiated).async { [self] in
                var results: [String: CodexConversationCheck] = [:]
                let deadline = ProcessInfo.processInfo.systemUptime + 30
                do {
                    let client = try CodexThreadClient(executable: executable, environment: environment, operationDeadline: deadline)
                    defer { client.close(); withExtendedLifetime(relay) {} }
                    var failure: String?
                    for record in records {
                        if cancellation.isCancelled { break }
                        if failure != nil {
                            results[record.id] = .unverified(reason: "前一项检查失败，本项未检查；请重试。")
                            continue
                        }
                        let result = CodexConversationCheck.read(id: record.id, directory: directories[record.id]!, client: client)
                        results[record.id] = result
                        // Stop on an ambiguous error rather than repeatedly hammering a broken host.
                        if case .unverified(let reason) = result { failure = reason }
                    }
                } catch {
                    for record in records { results[record.id] = .unverified(reason: error.localizedDescription) }
                }
                let completed = results
                RunLoop.main.perform { [self] in
                    busy = false; refreshCancellation = nil
                    guard !cancelled else { return }
                    checks.merge(completed) { _, new in new }; checkedAt = Date()
                    do {
                        var next = try CodexClusterCatalog.load(from: index)
                        for i in next.conversations.indices {
                            let record = next.conversations[i]
                            guard directories[record.id] != nil else { continue }
                            if case .available(let name) = completed[record.id], let name, !name.isEmpty {
                                next.conversations[i].title = name
                            }
                        }
                        try next.save(to: index); catalog = next
                        message = "刷新完成；状态仅代表本次检查，不会自动删除记录。"
                    } catch { message = error.localizedDescription }
                }
            }
        } catch {
            for record in records { checks[record.id] = .unverified(reason: error.localizedDescription) }
            message = error.localizedDescription
        }
    }
    func conversations(in cluster: UUID?) -> [CodexClusterConversation] {
        catalog.conversations.filter { $0.clusterID == cluster }.sorted { $0.lastOpened > $1.lastOpened }
    }
    func prepare(clusterID: UUID?, conversationID: String?, title: String, serverID: UUID?,
                 bridge: CodexBridge, completion: @escaping (CodexConversationLaunch) -> Void) {
        guard !busy, !loadFailed, !cancelled else { return }
        do {
            let existing = conversationID.flatMap { id in catalog.conversations.first { $0.id == id } }
            guard conversationID == nil || existing != nil else { throw ConfigurationError.invalid("请选择有效的对话。") }
            guard existing != nil || clusterID == nil || catalog.clusters.contains(where: { $0.id == clusterID }) else {
                throw ConfigurationError.invalid("请选择文件夹。")
            }
            guard existing != nil || catalog.conversations.count < 10000 else { throw ConfigurationError.invalid("对话数量已达上限。") }
            let name = try existing?.title ?? catalog.suggestedTitle(title)
            let directory = existing.map { self.directory(for: $0) } ?? projectsDirectory
                .appendingPathComponent("Conversations").appendingPathComponent(UUID().uuidString)
            if existing == nil {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            }
            let executable = try bridge.executable()
            var environment = try bridge.saveConnection()
            let relay = try bridge.socksRelay()
            if let relay { environment = try relay.environment(base: environment) }
            busy = true; message = "正在准备对话…"
            if let existing { checks.removeValue(forKey: existing.id) }
            DispatchQueue.global(qos: .userInitiated).async { [self] in
                let result: Result<(String, String), Error>
                do {
                    let client = try CodexThreadClient(executable: executable, environment: environment)
                    defer { client.close(); withExtendedLifetime(relay) {} }
                    if let existing {
                        let savedName = try client.read(existing.id, directory: directory.path)
                        var isDirectory: ObjCBool = false
                        guard FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
                            throw ConfigurationError.invalid("对话工作目录不存在，请恢复原目录后重试。")
                        }
                        result = .success((existing.id, savedName ?? name))
                    } else {
                        result = .success((try client.create(directory: directory.path, name: name), name))
                    }
                } catch { result = .failure(error) }
                RunLoop.main.perform { [self] in
                    busy = false
                    do {
                        let (id, savedName) = try result.get()
                        if cancelled && existing != nil { return }
                        var next = try CodexClusterCatalog.load(from: index)
                        let folderID: UUID?
                        if existing != nil {
                            guard let latest = next.conversations.first(where: { $0.id == id }) else {
                                throw ConfigurationError.invalid("请选择有效的对话。")
                            }
                            folderID = latest.clusterID
                        } else { folderID = clusterID }
                        let previous = next.conversations.first { $0.id == id }
                        var record = CodexClusterConversation(id: id, clusterID: folderID, title: savedName,
                            lastOpened: previous?.lastOpened ?? Date(), directory: directory.path)
                        record.sshBindings = previous?.sshBindings
                        next.conversations.removeAll { $0.id == id }; next.conversations.append(record)

                        try next.save(to: index); catalog = next; message = ""
                        checks[id] = .available(name: savedName)
                        guard !cancelled else { return }
                        completion(CodexConversationLaunch(threadID: id, directory: directory.path,
                            label: "Codex · " + savedName, isNew: existing == nil))
                    } catch {
                        if let existing {
                            if let request = error as? CodexThreadRequestError, request.isMissingThread(existing.id) {
                                checks[existing.id] = .missing
                                message = "未找到该 Codex 对话。可重试检查、移除记录或新建独立对话；原历史不会自动恢复。"
                            } else {
                                checks[existing.id] = .unverified(reason: error.localizedDescription)
                                message = "暂时无法验证对话，请检查 CLI、代理、权限和工作目录后重试。"
                            }
                        } else { message = error.localizedDescription }
                    }
                }
            }
        } catch { message = error.localizedDescription }
    }
}
