import AppKit
import MyTermCore

/// Exercise the real interactive launch and same-tab retry, without the user's
/// agent, known-hosts file, SSH settings or credentials.
enum SSHFallbackCheck {
    static func run(port: String) {
        do {
            NSApplication.shared.setActivationPolicy(.prohibited)
            let root = FileManager.default.temporaryDirectory.appendingPathComponent("ssh-retry-\(UUID())")
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            defer { try? FileManager.default.removeItem(at: root) }
            let key = root.appendingPathComponent("key")
            let generator = Process()
            generator.executableURL = URL(fileURLWithPath: "/usr/bin/ssh-keygen")
            generator.arguments = ["-q", "-t", "ed25519", "-N", "", "-f", key.path]
            try generator.run()
            generator.waitUntilExit()
            guard generator.terminationStatus == 0 else { throw ConfigurationError.invalid("Test key generation failed") }
            let config = root.appendingPathComponent("config")
            try "IdentityAgent none\nUserKnownHostsFile /dev/null\nGlobalKnownHostsFile /dev/null\n".write(to: config, atomically: true, encoding: .utf8)
            let store = SQLitePasswordStore(directory: root.appendingPathComponent("credentials"))
            for wrapped in [false, true] {
                var server = try Server(host: "127.0.0.1", user: "fixture", port: port, identityFile: key.path).validated()
                server.trzszEnabled = wrapped
                try store.save("fixture-only", account: SSHPasswordMemory.destinationAccount(for: server))
                let tab = TerminalSession(label: "SSH retry", executable: "/usr/bin/ssh", arguments: [], server: server,
                                          sshConfig: config.path, passwordStore: store)
                defer { tab.stop() }
                tab.start()
                let end = Date().addingTimeInterval(12)
                while !tab.canReconnect && !tab.historySnapshot().text.contains("FALLBACK_OK") && Date() < end {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                }
                guard tab.historySnapshot().text.contains("FALLBACK_OK") else {
                    throw ConfigurationError.invalid("Key-limit retry failed (trzsz=\(wrapped), status=\(tab.status))")
                }
            }
            print("PASS: SSH key limit, one same-tab password reconnect with and without trzsz")
        } catch { fputs("FAIL: \(error.localizedDescription)\n", stderr); exit(1) }
    }
}
