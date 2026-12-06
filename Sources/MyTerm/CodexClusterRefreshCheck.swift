import Foundation
import MyTermCore

/// The GUI suite exercises loading/failure/cancellation against an isolated adapter.
enum CodexClusterRefreshCheck {
    static func run(root: URL, bridge: CodexBridge) throws {
        func require(_ condition: Bool, _ message: String) throws {
            if !condition { throw ConfigurationError.invalid("Cluster refresh: " + message) }
        }
        let directory = root.appendingPathComponent("refresh-check")
        let index = directory.appendingPathComponent("codex-clusters.json")
        var catalog = CodexClusterCatalog()
        let cluster = try catalog.ensureDefaultCluster()
        let thread = UUID().uuidString
        let opened = Date(timeIntervalSince1970: 100)
        catalog.conversations.append(.init(id: thread, clusterID: cluster.id, title: "Cached title", lastOpened: opened))
        try catalog.save(to: index)
        let model = CodexClusterModel(root: directory)
        let originalPath = model.directory(for: cluster.id)
        model.renameCluster(cluster.id, name: "Renamed default")
        try require(model.defaultCluster() == cluster.id && model.directory(for: cluster.id) == originalPath,
                    "Renaming the default changed its identity or directory")
        try require(model.checks.isEmpty, "Initial status must be unchecked")
        let executable = bridge.connection.executable
        defer { bridge.connection.executable = executable }
        bridge.connection.executable = "/usr/bin/false"
        model.refresh(clusterID: cluster.id, bridge: bridge)
        try require(model.busy, "Refresh did not publish loading state: " + model.message)
        let deadline = Date().addingTimeInterval(5)
        while model.busy && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!model.busy, "Failed adapter left UI busy")
        guard case .unverified = model.checks[thread] else {
            throw ConfigurationError.invalid("Failed adapter must leave conversation unverified")
        }
        let saved = try CodexClusterCatalog.load(from: index)
        try require(saved.conversations == catalog.conversations, "Failure altered history index or opening date")
        let adapter = root.appendingPathComponent("metadata-adapter")
        let response = try JSONSerialization.data(withJSONObject: ["id": 2, "result": ["thread": [
            "id": thread, "cwd": originalPath!.path, "name": "Updated title"
        ]]])
        let quoted = "'" + String(decoding: response, as: UTF8.self).replacingOccurrences(of: "'", with: "'\\''") + "'"
        let script = """
        #!/bin/bash
        while IFS= read -r line; do
          case "$line" in
            *'"method":"initialize"'*) printf '%s\\n' '{"id":1,"result":{}}' ;;
            *'thread'*'read'*) printf '%s\\n' \(quoted) ;;
            *'"method":"initialized"'*) ;;
            *) exit 7 ;;
          esac
        done
        """
        try script.write(to: adapter, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: adapter.path)
        bridge.connection.executable = adapter.path
        model.refresh(clusterID: cluster.id, bridge: bridge)
        try require(model.busy && model.checks[thread] == nil, "Retry must clear stale status while loading")
        let retryDeadline = Date().addingTimeInterval(5)
        while model.busy && Date() < retryDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!model.busy && model.checks[thread] == .available(name: "Updated title"),
                    "Metadata retry failed: " + String(describing: model.checks[thread]))
        let refreshed = try CodexClusterCatalog.load(from: index)
        try require(refreshed.conversations.first?.title == "Updated title" && refreshed.conversations.first?.lastOpened == opened,
                    "Refresh failed to persist the new title or changed the opening date")
        // Exact protocol evidence of deletion on launch must become actionable state.
        let missingResponse = try JSONSerialization.data(withJSONObject: ["id": 2, "error": [
            "code": -32600, "message": "no rollout found for thread id \(thread)"
        ]])
        let missingQuoted = "'" + String(decoding: missingResponse, as: UTF8.self).replacingOccurrences(of: "'", with: "'\\''") + "'"
        try script.replacingOccurrences(of: quoted, with: missingQuoted).write(to: adapter, atomically: true, encoding: .utf8)
        var resumedMissing = false
        model.prepare(clusterID: cluster.id, conversationID: thread, title: "Unused", serverID: nil, bridge: bridge) { _ in resumedMissing = true }
        let missingDeadline = Date().addingTimeInterval(5)
        while model.busy && Date() < missingDeadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        try require(!model.busy && !resumedMissing && model.checks[thread] == .missing,
                    "Deleted conversation launch was not converted to missing state")
        let afterMissing = try CodexClusterCatalog.load(from: index)
        try require(afterMissing.conversations == refreshed.conversations,
                    "Missing launch deleted or replaced the original conversation")
        func finishPreparation() throws {
            let limit = Date().addingTimeInterval(5)
            while model.busy && Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
            try require(!model.busy, "Recovery left preparation busy")
        }
        let deniedResponse = try JSONSerialization.data(withJSONObject: ["id": 2, "error": ["code": -32600, "message": "Permission denied"]])
        let deniedQuoted = "'" + String(decoding: deniedResponse, as: UTF8.self).replacingOccurrences(of: "'", with: "'\\''") + "'"
        try script.replacingOccurrences(of: quoted, with: deniedQuoted).write(to: adapter, atomically: true, encoding: .utf8)
        model.prepare(clusterID: nil, conversationID: thread, title: "Unused", serverID: nil, bridge: bridge) { _ in resumedMissing = true }
        try finishPreparation()
        guard case .unverified = model.checks[thread] else { throw ConfigurationError.invalid("Permission failure was treated as deletion") }
        try require(!resumedMissing && model.catalog.conversations == refreshed.conversations, "Transient failure mutated or opened the conversation")
        try FileManager.default.createDirectory(at: originalPath!, withIntermediateDirectories: true)
        try script.write(to: adapter, atomically: true, encoding: .utf8)
        model.prepare(clusterID: nil, conversationID: thread, title: "Unused", serverID: nil, bridge: bridge) { launch in
            resumedMissing = launch.threadID == thread && !launch.isNew && launch.directory == originalPath!.path
        }
        try finishPreparation()
        try require(resumedMissing && model.checks[thread] == .available(name: "Updated title"), "Retry did not resume the restored original thread")
        let createdID = UUID().uuidString
        let createScript = """
        #!/bin/bash
        while IFS= read -r line; do
          case "$line" in
            *'"method":"initialize"'*) printf '%s\\n' '{"id":1,"result":{}}' ;;
            *'thread'*'start'*) printf '%s\\n' '{"id":2,"result":{"thread":{"id":"\(createdID)"}}}' ;;
            *'thread'*'name'*'set'*) printf '%s\\n' '{"id":3,"result":{}}' ;;
            *'"method":"initialized"'*) ;;
            *) exit 9 ;;
          esac
        done
        """
        try createScript.write(to: adapter, atomically: true, encoding: .utf8)
        let customRoot = root.appendingPathComponent("new-conversation-location")
        try FileManager.default.createDirectory(at: customRoot, withIntermediateDirectories: true)
        model.setProjectsDirectory(customRoot)
        var created: CodexConversationLaunch?
        model.prepare(clusterID: nil, conversationID: nil, title: "Separate discussion", serverID: nil, bridge: bridge) { created = $0 }
        try finishPreparation()
        try require(created?.threadID == createdID && created?.isNew == true && created?.directory != originalPath!.path,
                    "New conversation reused deleted history or its working directory")
        let newRecord = model.catalog.conversations.first { $0.id == createdID }
        try require(newRecord?.clusterID == nil && newRecord?.directory == created?.directory && model.catalog.conversations.count == 2,
                    "Ungrouped creation failed or removed the old record")
        try require(created?.directory.hasPrefix(customRoot.appendingPathComponent("Conversations").path + "/") == true,
                    "Custom storage preference did not affect actual new-conversation creation")
        model.setProjectsDirectory(nil)
        let restored = CodexClusterModel(root: directory)
        try require(restored.projectsDirectory == restored.defaultDirectory && restored.catalog.conversations.first(where: { $0.id == createdID })?.directory == created?.directory,
                    "Restoring the default moved an existing conversation or failed to persist")
        print("PASS: deleted-thread launch → missing state; permission error → unverified; retry resumes original; independent ungrouped creation preserves old history index")
        let cancelled = CodexClusterModel(root: directory)
        cancelled.cancelLaunch()
        cancelled.refresh(clusterID: cluster.id, bridge: bridge)
        try require(!cancelled.busy && cancelled.checks.isEmpty, "Cancelled chooser started refresh")
        print("PASS: cluster identity; metadata failure/retry; title persistence without date changes; loading and cancellation")
    }
}
