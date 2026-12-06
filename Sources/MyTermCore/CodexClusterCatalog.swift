import Foundation

public struct CodexCluster: Codable, Identifiable, Equatable {
    public let id: UUID
    public var name: String
    public let folder: String
    public var directory: String? = nil
}
public struct CodexClusterConversation: Codable, Identifiable, Equatable {
    public let id: String
    public var clusterID: UUID?
    public var directory: String? = nil
    public var title: String
    public var lastOpened: Date
    public var sshBindings: [CodexSSHBinding]? = nil
    public init(id: String, clusterID: UUID?, title: String, lastOpened: Date, directory: String? = nil) {
        self.id = id; self.clusterID = clusterID; self.title = title; self.lastOpened = lastOpened; self.directory = directory
    }
}
/// Saved-server identity survives reconnects. Labels are snapshots, never credentials.
public struct CodexSSHBinding: Codable, Equatable, Identifiable {
    public let id: UUID
    public var name: String
    public var host: String
    public init(id: UUID, name: String, host: String) { self.id = id; self.name = name; self.host = host }
}
/// Stores MyTerm's organization only. Codex owns transcripts, authentication and titles.
public struct CodexClusterCatalog: Codable {
    /// Includes migration headroom for preserving per-conversation working paths.
    public static let maximumIndexBytes = 32 * 1048576
    public var version = 2
    public var projectsDirectory: String? = nil
    public var defaultClusterID: UUID? = nil
    public var clusters: [CodexCluster] = []
    public var conversations: [CodexClusterConversation] = []
    public var serverClusters: [String: UUID] = [:]
    public init() {}
    public mutating func recordSSH(_ binding: CodexSSHBinding, conversationID: String) throws {
        guard let i = conversations.firstIndex(where: { $0.id == conversationID }) else {
            throw ConfigurationError.invalid("请选择有效的对话。")
        }
        var bindings = conversations[i].sshBindings ?? []
        bindings.removeAll { $0.id == binding.id }; bindings.append(binding)
        conversations[i].sshBindings = bindings
        conversations[i].lastOpened = Date()
    }
    public func suggestedTitle(_ input: String) throws -> String {
        let base = try Self.validatedName(input)
        let used = Set(conversations.map { $0.title.lowercased() })
        if !used.contains(base.lowercased()) { return base }
        for n in 2...10002 {
            let suffix = " · \(n)"
            let candidate = String(base.prefix(100 - suffix.count)) + suffix
            if !used.contains(candidate.lowercased()) { return candidate }
        }
        throw ConfigurationError.invalid("无法生成唯一对话名称。")
    }
    public mutating func ensureDefaultCluster() throws -> CodexCluster {
        if let id = defaultClusterID, let cluster = clusters.first(where: { $0.id == id }) { return cluster }
        let cluster = try addCluster("Default")
        defaultClusterID = cluster.id
        return cluster
    }
    public static func validatedName(_ input: String) throws -> String {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 100,
              !name.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
            throw ConfigurationError.invalid("名称需为 1–100 个字符，不能包含控制字符。")
        }
        return name
    }
    public mutating func addCluster(_ input: String) throws -> CodexCluster {
        let name = try Self.validatedName(input)
        if let existing = clusters.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) { return existing }
        guard clusters.count < 500 else { throw ConfigurationError.invalid("文件夹数量已达上限。") }
        let id = UUID()
        let safe = name.map { "/\\:".contains($0) ? "-" : $0 }
        let cluster = CodexCluster(id: id, name: name, folder: String(safe.prefix(40)) + "-" + id.uuidString.prefix(8))
        clusters.append(cluster)
        return cluster
    }
    /// Pin existing paths before changing the default; Codex histories retain their original cwd.
    public mutating func setProjectsDirectory(_ directory: String?, defaultDirectory: URL) throws {
        if let directory { try Self.validateDirectory(directory) }
        for i in conversations.indices {
            conversations[i].directory = conversationDirectory(conversations[i], defaultDirectory: defaultDirectory).path
        }
        for i in clusters.indices {
            clusters[i].directory = directoryURL(for: clusters[i], defaultDirectory: defaultDirectory).path
        }
        projectsDirectory = directory
    }
    public func directoryURL(for cluster: CodexCluster, defaultDirectory: URL) -> URL {
        if let path = cluster.directory { return URL(fileURLWithPath: path) }
        return (projectsDirectory.map { URL(fileURLWithPath: $0) } ?? defaultDirectory).appendingPathComponent(cluster.folder)
    }
    /// Names are presentation only; folders, thread IDs and SSH associations stay stable.
    public mutating func renameCluster(_ id: UUID, name: String) throws {
        let name = try Self.validatedName(name)
        guard let index = clusters.firstIndex(where: { $0.id == id }) else {
            throw ConfigurationError.invalid("请选择文件夹。")
        }
        guard !clusters.contains(where: { $0.id != id && $0.name.caseInsensitiveCompare(name) == .orderedSame }) else {
            throw ConfigurationError.invalid("已有同名文件夹。")
        }
        clusters[index].name = name
    }
    private static func validateDirectory(_ path: String) throws {
        guard path.hasPrefix("/"), !path.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
            throw ConfigurationError.invalid("对话工作目录必须是有效的绝对路径。")
        }
    }
    public mutating func removeConversation(_ id: String, openThreads: Set<String>) throws {
        guard !openThreads.contains(id) else { throw ConfigurationError.invalid("请先关闭该对话的 Codex 标签。") }
        conversations.removeAll { $0.id == id }
    }
    /// Folders organize records only. Pin cwd before detaching, including open threads.
    public mutating func removeCluster(_ id: UUID, openThreads: Set<String>, defaultDirectory: URL? = nil) throws {
        guard let folder = clusters.first(where: { $0.id == id }) else { return }
        var next = self
        for i in next.conversations.indices where next.conversations[i].clusterID == id {
            if next.conversations[i].directory == nil {
                if let path = folder.directory { next.conversations[i].directory = path }
                else if let base = projectsDirectory.map({ URL(fileURLWithPath: $0) }) ?? defaultDirectory {
                    next.conversations[i].directory = base.appendingPathComponent(folder.folder).path
                } else { throw ConfigurationError.invalid("无法确定原工作目录，未移除文件夹。") }
            }
            next.conversations[i].clusterID = nil
        }
        next.serverClusters = serverClusters.filter { $0.value != id }
        next.clusters.removeAll { $0.id == id }
        if next.defaultClusterID == id { next.defaultClusterID = nil }
        self = next
    }
    public func conversationDirectory(_ record: CodexClusterConversation, defaultDirectory: URL) -> URL {
        if let path = record.directory { return URL(fileURLWithPath: path) }
        if let folder = clusters.first(where: { $0.id == record.clusterID }) {
            return directoryURL(for: folder, defaultDirectory: defaultDirectory)
        }
        return (projectsDirectory.map { URL(fileURLWithPath: $0) } ?? defaultDirectory)
            .appendingPathComponent("Conversations").appendingPathComponent(record.id)
    }
    public mutating func moveConversation(_ id: String, to folder: UUID?, defaultDirectory: URL) throws {
        guard folder == nil || clusters.contains(where: { $0.id == folder }),
              let i = conversations.firstIndex(where: { $0.id == id }) else {
            throw ConfigurationError.invalid("请选择有效的对话和文件夹。")
        }
        conversations[i].directory = conversationDirectory(conversations[i], defaultDirectory: defaultDirectory).path
        conversations[i].clusterID = folder
    }
    public func uniqueTitle(_ input: String, cluster: UUID?, now: Date = Date()) throws -> String {
        let base = try Self.validatedName(input)
        let used = Set(conversations.filter { $0.clusterID == cluster }.map(\.title))
        if !used.contains(base) { return base }
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM-dd HH:mm:ss"
        let timestamped = base + " · " + formatter.string(from: now)
        if !used.contains(timestamped) { return timestamped }
        formatter.dateFormat = "MM-dd HH:mm:ss.SSS"
        let precise = base + " · " + formatter.string(from: now)
        if !used.contains(precise) { return precise }
        throw ConfigurationError.invalid("无法生成唯一对话名称。")
    }
    public func validate() throws {
        guard (1...2).contains(version), clusters.count <= 500, conversations.count <= 10000,
              Set(clusters.map(\.id)).count == clusters.count,
              Set(conversations.map(\.id)).count == conversations.count else { throw ConfigurationError.invalid("对话索引格式无效。") }
        if let projectsDirectory { try Self.validateDirectory(projectsDirectory) }
        for cluster in clusters {
            if let directory = cluster.directory { try Self.validateDirectory(directory) }
            _ = try Self.validatedName(cluster.name)
            guard !cluster.folder.isEmpty, !cluster.folder.contains("/"), !cluster.folder.contains("\\"),
                  cluster.folder != ".", cluster.folder != ".." else { throw ConfigurationError.invalid("文件夹目录无效。") }
        }
        for conversation in conversations {
            if let bindings = conversation.sshBindings {
                guard Set(bindings.map(\.id)).count == bindings.count,
                      bindings.allSatisfy({ !$0.name.isEmpty && $0.name.count <= 1024 && $0.host.count <= 1024 &&
                          !($0.name + $0.host).unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) }) else {
                    throw ConfigurationError.invalid("对话索引格式无效。")
                }
            }
            if let directory = conversation.directory { try Self.validateDirectory(directory) }
            guard (version != 1 || conversation.clusterID != nil), UUID(uuidString: conversation.id) != nil, (conversation.clusterID == nil || clusters.contains(where: { $0.id == conversation.clusterID })),
                  !conversation.title.isEmpty, conversation.title.count <= 1024 else { throw ConfigurationError.invalid("对话索引格式无效。") }
        }
    }
    public static func load(from url: URL) throws -> Self {
        guard FileManager.default.fileExists(atPath: url.path) else { return Self() }
        let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber
        guard let size, size.intValue <= Self.maximumIndexBytes else { throw ConfigurationError.invalid("对话索引过大。") }
        let data = try Data(contentsOf: url)
        var value = try JSONDecoder().decode(Self.self, from: data)
        try value.validate()
        if value.version == 1 {
            let base = url.deletingLastPathComponent().appendingPathComponent("CodexProjects")
            for i in value.conversations.indices {
                value.conversations[i].directory = value.conversationDirectory(value.conversations[i], defaultDirectory: base).path
            }
            // Only the untouched automatic Default becomes Ungrouped. Renamed
            // defaults are user folders and retain their identities and names.
            if let id = value.defaultClusterID,
               value.clusters.contains(where: { $0.id == id && $0.name == "Default" }) {
                try value.removeCluster(id, openThreads: [], defaultDirectory: base)
            }
            value.defaultClusterID = nil
            value.version = 2
        }
        try value.validate(); return value
    }
    public func save(to url: URL) throws {
        try validate()
        let encoded = try JSONEncoder().encode(self)
        guard encoded.count <= Self.maximumIndexBytes else { throw ConfigurationError.invalid("对话索引过大。") }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Keep exact legacy bytes once before the first v2 write. Never replace
        // this recovery copy or touch Codex's own databases/transcripts.
        let backup = url.appendingPathExtension("v1-backup")
        if version == 2, FileManager.default.fileExists(atPath: url.path),
           !FileManager.default.fileExists(atPath: backup.path) {
            let previous = try Data(contentsOf: url)
            if let object = try? JSONSerialization.jsonObject(with: previous) as? [String: Any], object["version"] as? Int == 1 {
                try FileManager.default.copyItem(at: url, to: backup)
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
            }
        }
        // Optional SSH metadata extends v2 without changing legacy folder/cwd semantics.
        let sshBackup = url.appendingPathExtension("pre-ssh-backup")
        if conversations.contains(where: { $0.sshBindings != nil }), FileManager.default.fileExists(atPath: url.path),
           !FileManager.default.fileExists(atPath: sshBackup.path) {
            let previous = try Data(contentsOf: url)
            if let object = try? JSONSerialization.jsonObject(with: previous) as? [String: Any],
               let records = object["conversations"] as? [[String: Any]], !records.contains(where: { $0["sshBindings"] != nil }) {
                try FileManager.default.copyItem(at: url, to: sshBackup)
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: sshBackup.path)
            }
        }
        try encoded.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}

public struct CodexConversationLaunch {
    public let threadID: String
    public let directory: String
    public let label: String
    public let isNew: Bool
    public init(threadID: String, directory: String, label: String, isNew: Bool) {
        self.threadID = threadID; self.directory = directory; self.label = label; self.isNew = isNew
    }
}
