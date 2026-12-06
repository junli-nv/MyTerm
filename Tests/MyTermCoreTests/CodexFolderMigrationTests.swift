import Foundation
import MyTermCore

func checkCodexFolderMigration(root: URL) throws {
    try checkCodexIndexWriteLimit(root: root)
    let base = root.appendingPathComponent("CodexProjects")
    var old = CodexClusterCatalog(); old.version = 1
    let automatic = try old.ensureDefaultCluster()
    let folder = try old.addCluster("User folder")
    let id = UUID().uuidString, other = UUID().uuidString
    let date = Date(timeIntervalSince1970: 123)
    old.conversations = [.init(id: id, clusterID: automatic.id, title: "Original", lastOpened: date),
                         .init(id: other, clusterID: folder.id, title: "Other", lastOpened: date)]
    old.serverClusters["old-ssh"] = automatic.id
    let original = old.directoryURL(for: automatic, defaultDirectory: base)
    let groupedDirectory = old.directoryURL(for: folder, defaultDirectory: base)
    let file = root.appendingPathComponent("migration.json")
    try old.save(to: file)
    let legacyBytes = try Data(contentsOf: file)
    var migrated = try CodexClusterCatalog.load(from: file)
    checkEqual(try Data(contentsOf: file), legacyBytes)
    checkEqual(migrated.version, 2)
    checkEqual(migrated.conversations.map(\.id), [id, other])
    checkEqual(migrated.conversations.first?.clusterID, nil)
    checkEqual(migrated.conversations.first?.directory, original.path)
    checkEqual(migrated.conversations.last?.directory, groupedDirectory.path)
    checkEqual(migrated.conversations.map(\.lastOpened), [date, date])
    checkFalse(migrated.clusters.contains { $0.id == automatic.id })
    checkEqual(migrated.clusters, [folder])
    try migrated.moveConversation(id, to: folder.id, defaultDirectory: base)
    checkEqual(migrated.conversations.first?.clusterID, folder.id)
    checkEqual(migrated.conversations.first?.directory, original.path)
    // A running conversation remains intact when its purely organizational folder goes away.
    try migrated.removeCluster(folder.id, openThreads: [id, other], defaultDirectory: base)
    checkEqual(migrated.conversations.map(\.id), [id, other])
    checkEqual(migrated.conversations.compactMap(\.clusterID), [])
    checkEqual(migrated.conversations.last?.directory, groupedDirectory.path)
    checkThrows(try migrated.removeConversation(id, openThreads: [id]))
    try migrated.setProjectsDirectory(root.appendingPathComponent("new-location").path, defaultDirectory: base)
    checkEqual(migrated.conversations.first?.directory, original.path)
    try migrated.save(to: file)
    checkEqual(try Data(contentsOf: file.appendingPathExtension("v1-backup")), legacyBytes)
    checkEqual(try CodexClusterCatalog.load(from: file).conversations, migrated.conversations)
    try migrated.removeConversation(id, openThreads: [])
    checkEqual(migrated.conversations.map(\.id), [other])
    checkThrows(try migrated.moveConversation(other, to: UUID(), defaultDirectory: base))
    // A renamed automatic default is intentional organization and must not disappear.
    try old.renameCluster(automatic.id, name: "Renamed default")
    try old.save(to: file)
    let renamed = try CodexClusterCatalog.load(from: file)
    checkEqual(renamed.clusters.count, 2)
    checkEqual(renamed.conversations.first?.clusterID, automatic.id)
    checkEqual(renamed.conversations.first?.directory, original.path)
    checkEqual(renamed.defaultClusterID, nil)
    var future = renamed; future.version = 3
    checkThrows(try future.save(to: file))
}

func checkCodexIndexWriteLimit(root: URL) throws {
    var legacy = CodexClusterCatalog(); legacy.version = 1
    let folder = try legacy.addCluster("Large index fixture")
    legacy.clusters[0].directory = "/tmp/" + String(repeating: "p", count: 900)
    legacy.conversations = (0..<5000).map { _ in
        .init(id: UUID().uuidString, clusterID: folder.id, title: String(repeating: "t", count: 900), lastOpened: Date(timeIntervalSince1970: 1))
    }
    let file = root.appendingPathComponent("large-v1.json")
    try legacy.save(to: file)
    let original = try Data(contentsOf: file)
    checkEqual(original.count < 8 * 1048576, true)
    var migrated = try CodexClusterCatalog.load(from: file)
    checkEqual(try JSONEncoder().encode(migrated).count > 8 * 1048576, true)
    // The new matching read/write budget accommodates normal v1 path expansion.
    try migrated.save(to: file)
    let readable = try Data(contentsOf: file)
    checkEqual(try CodexClusterCatalog.load(from: file).conversations.count, 5000)
    checkEqual(try Data(contentsOf: file.appendingPathExtension("v1-backup")), original)
    for i in migrated.conversations.indices { migrated.conversations[i].directory = "/tmp/" + String(repeating: "p", count: 7000) }
    checkEqual(try JSONEncoder().encode(migrated).count > CodexClusterCatalog.maximumIndexBytes, true)
    checkThrows(try migrated.save(to: file), "An oversized index must not replace the readable original")
    checkEqual(try Data(contentsOf: file), readable)
    migrated.conversations.removeLast(4000)
    try migrated.save(to: file)
    checkEqual(try CodexClusterCatalog.load(from: file).conversations.count, 1000)
    checkEqual(try Data(contentsOf: file.appendingPathExtension("v1-backup")), original)
}
