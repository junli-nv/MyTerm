import Foundation
import MyTermCore

func checkCodexSSHConversations(root: URL) throws {
    var catalog = CodexClusterCatalog()
    let folder = try catalog.addCluster("Legacy folder")
    let id = UUID().uuidString, date = Date(timeIntervalSince1970: 123)
    catalog.conversations = [.init(id: id, clusterID: folder.id, title: "集群 A", lastOpened: date, directory: "/tmp/original-project")]
    let file = root.appendingPathComponent("ssh-association.json")
    try catalog.save(to: file)
    let original = try Data(contentsOf: file)
    let a = CodexSSHBinding(id: UUID(), name: "集群 A", host: "a.invalid")
    let b = CodexSSHBinding(id: UUID(), name: "集群 B", host: "b.invalid")
    checkEqual(try catalog.suggestedTitle("集群 A"), "集群 A · 2")
    catalog.conversations.append(.init(id: UUID().uuidString, clusterID: nil, title: "集群 A · 2", lastOpened: date))
    checkEqual(try catalog.suggestedTitle("集群 A"), "集群 A · 3")
    let long = String(repeating: "集", count: 100)
    catalog.conversations.append(.init(id: UUID().uuidString, clusterID: nil, title: long, lastOpened: date))
    checkEqual(try catalog.suggestedTitle(long).count, 100)
    try catalog.recordSSH(a, conversationID: id)
    try catalog.save(to: file)
    checkEqual(try Data(contentsOf: file.appendingPathExtension("pre-ssh-backup")), original)
    var resumed = try CodexClusterCatalog.load(from: file)
    checkEqual(resumed.conversations.first?.sshBindings, [a])
    // Reconnecting through another terminal tab uses the same saved-server ID.
    var reconnected = a; reconnected.name = "集群 A renamed"
    try resumed.recordSSH(reconnected, conversationID: id)
    checkEqual(resumed.conversations.first?.sshBindings, [reconnected])
    try resumed.recordSSH(b, conversationID: id)
    checkEqual(resumed.conversations.first?.sshBindings, [reconnected, b])
    checkEqual(resumed.conversations.first?.directory, "/tmp/original-project")
    checkEqual(resumed.conversations.first?.title, "集群 A")
    checkEqual(resumed.conversations.first?.clusterID, folder.id)
    try resumed.recordSSH(a, conversationID: id)
    checkEqual(resumed.conversations.first?.sshBindings, [b, a])
    try resumed.save(to: file)
    checkEqual(try CodexClusterCatalog.load(from: file).conversations.first?.sshBindings, [b, a])
    checkEqual(try Data(contentsOf: file.appendingPathExtension("pre-ssh-backup")), original)
    try resumed.removeCluster(folder.id, openThreads: [], defaultDirectory: root)
    checkEqual(resumed.conversations.first?.sshBindings, [b, a])
    checkEqual(resumed.conversations.first?.directory, "/tmp/original-project")
    checkThrows(try resumed.removeConversation(id, openThreads: [id]))
    try resumed.removeConversation(id, openThreads: [])
    checkEqual(resumed.conversations.count, 2)
    checkThrows(try resumed.recordSSH(a, conversationID: id))
    var invalid = catalog
    invalid.conversations[0].sshBindings = [a, a]
    checkThrows(try invalid.save(to: file))
}
