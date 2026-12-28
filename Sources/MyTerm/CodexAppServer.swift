import Foundation
import MyTermCore
import Darwin

/// One child and one capability per SSH conversation. Neither the credential
/// nor a listening port is shared through the external MCP descriptor.
final class CodexAppServer {
    private let child = Process()
    private let diagnostics = Pipe()
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent("mt-server-" + UUID().uuidString)
    private let token = UUID().uuidString + UUID().uuidString
    private let session: URLSession
    private(set) var address = ""
    private(set) var channel: CodexCompletionChannel?
    static let tokenKey = "MYTERM_PRIVATE_CODEX_TOKEN"

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForRequest = 10
        configuration.httpCookieStorage = nil
        session = URLSession(configuration: configuration)
    }

    func start(executable: String, environment: [String: String], arguments: [String],
               conversation: CodexConversationLaunch) async throws {
        let manager = FileManager.default
        try manager.createDirectory(at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let file = root.appendingPathComponent("capability")
        guard manager.createFile(atPath: file.path, contents: Data(token.utf8), attributes: [.posixPermissions: 0o600]),
              let sandbox = arguments.firstIndex(of: "--sandbox") else { throw URLError(.cannotCreateFile) }
        child.executableURL = URL(fileURLWithPath: executable)
        child.currentDirectoryURL = URL(fileURLWithPath: conversation.directory)
        child.environment = environment
        child.arguments = Array(arguments[..<sandbox]) + ["-c", "sandbox_mode=\"read-only\"",
            "app-server", "--listen", "ws://127.0.0.1:0", "--ws-auth", "capability-token", "--ws-token-file", file.path]
        child.standardInput = FileHandle.nullDevice
        child.standardOutput = FileHandle.nullDevice
        child.standardError = diagnostics
        try child.run()
        let reader = diagnostics.fileHandleForReading
        let fd = reader.fileDescriptor
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        var pending = Data()
        let prefix = "listening on: ws://127.0.0.1:"
        let deadline = ProcessInfo.processInfo.systemUptime + 8
        while address.isEmpty {
            guard child.isRunning, ProcessInfo.processInfo.systemUptime < deadline, pending.count < 65536 else {
                throw URLError(.cannotConnectToHost)
            }
            var bytes = [UInt8](repeating: 0, count: 4096)
            let n = Darwin.read(fd, &bytes, bytes.count)
            if n > 0 { pending.append(contentsOf: bytes.prefix(n)) }
            while let end = pending.firstIndex(of: 10) {
                let line = String(decoding: pending[..<end], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
                pending.removeSubrange(...end)
                if line.hasPrefix(prefix), let port = UInt16(line.dropFirst(prefix.count)), port > 0 {
                    address = "ws://127.0.0.1:\(port)"
                }
            }
            if address.isEmpty { try await Task.sleep(nanoseconds: 40_000_000) }
        }
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) & ~O_NONBLOCK)
        reader.readabilityHandler = { handle in
            if handle.availableData.isEmpty { handle.readabilityHandler = nil }
        }
        var request = URLRequest(url: URL(string: address)!)
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        let socket = session.webSocketTask(with: request)
        socket.maximumMessageSize = 32 * 1024 * 1024
        socket.resume()
        let timeout = Task {
            try await Task.sleep(nanoseconds: 15_000_000_000)
            socket.cancel(with: .goingAway, reason: nil)
        }
        defer { timeout.cancel() }
        func rpc(_ method: String, _ id: Int?, _ params: [String: Any]) async throws -> [String: Any] {
            var body: [String: Any] = ["method": method, "params": params]
            if let id { body["id"] = id }
            try await socket.send(.string(String(decoding: try JSONSerialization.data(withJSONObject: body), as: UTF8.self)))
            guard let id else { return [:] }
            while true {
                let data: Data
                switch try await socket.receive() {
                case .string(let s): data = Data(s.utf8)
                case .data(let d): data = d
                default: throw URLError(.cannotDecodeContentData)
                }
                guard let reply = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      reply["id"] as? Int == id else { continue }
                guard let result = reply["result"] as? [String: Any] else { throw URLError(.badServerResponse) }
                return result
            }
        }
        _ = try await rpc("initialize", 1, ["clientInfo": ["name": "myterm", "version": "4.0"]])
        _ = try await rpc("initialized", nil, [:])
        let resumed = try await rpc("thread/resume", 2, ["threadId": conversation.threadID,
            "sandbox": "read-only", "approvalPolicy": "on-request"])
        guard (resumed["sandbox"] as? [String: Any])?["type"] as? String == "readOnly",
              let thread = resumed["thread"] as? [String: Any],
              thread["id"] as? String == conversation.threadID, let cwd = thread["cwd"] as? String,
              URL(fileURLWithPath: cwd).resolvingSymlinksInPath().path ==
              URL(fileURLWithPath: conversation.directory).resolvingSymlinksInPath().path
        else { throw URLError(.badServerResponse) }
        channel = CodexCompletionChannel(threadID: conversation.threadID, initializedSocket: socket)
    }

    func configureTerminal(arguments: inout [String], environment: inout [String: String]) {
        guard let resume = arguments.firstIndex(of: "resume") else { return }
        environment[Self.tokenKey] = token
        arguments = ["--remote", address, "--remote-auth-token-env", Self.tokenKey,
                     "-c", "tui.collapse_turn_details=true"] + Array(arguments[resume...])
    }

    func stop() {
        channel?.close()
        session.invalidateAndCancel()
        diagnostics.fileHandleForReading.readabilityHandler = nil
        if child.isRunning { child.terminate() }
        try? FileManager.default.removeItem(at: root)
    }
    deinit { stop() }
}
