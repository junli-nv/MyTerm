import Foundation
import MyTermCore

/// Each controller is scoped to one verified thread. Keep draining server
/// notifications while idle so a long tool call cannot fill its receive buffer.
final class CodexCompletionChannel {
    let threadID: String
    private let socket: URLSessionWebSocketTask
    private var testReply: (id: String, receive: ([String: Any]) -> Void)?

    func checkTool(_ tool: String, arguments: [String: Any], reply: @escaping ([String: Any]) -> Void) throws {
        guard CommandLine.arguments.contains("--codex-background-check"), testReply == nil else {
            throw ConfigurationError.invalid("Unexpected test RPC")
        }
        let id = UUID().uuidString
        let params: [String: Any] = ["threadId": threadID, "server": "myterm", "tool": tool, "arguments": arguments]
        let request: [String: Any] = ["id": id, "method": "mcpServer/tool/call", "params": params]
        let data = try JSONSerialization.data(withJSONObject: request)
        testReply = (id, reply)
        socket.send(.string(String(decoding: data, as: UTF8.self))) { _ in }
    }

    private var callbacks = [UUID: (Bool) -> Void]()
    private(set) var closed = false
    var disconnected: (() -> Void)?
    var turnCompleted: (() -> Void)?

    init(threadID: String, initializedSocket: URLSessionWebSocketTask) {
        self.threadID = threadID
        socket = initializedSocket
        receive()
    }

    deinit { socket.cancel(with: .goingAway, reason: nil) }
    func cancelPending() { callbacks.removeAll() }
    func close() {
        guard !closed else { return }
        closed = true
        disconnected?()
        socket.cancel(with: .goingAway, reason: nil)
        let pending = callbacks
        callbacks.removeAll()
        pending.values.forEach { $0(false) }
    }

    func deliver(_ result: [String: Any], completion: @escaping (Bool) -> Void) {
        let id = UUID()
        send(id, message: try? CodexCompletionMessage.encode(id: id, threadID: threadID, result: result), completion)
    }

    func answer(_ question: UUID, text: String, completion: @escaping (Bool) -> Void) {
        let id = UUID()
        let payload = ["question_id": question.uuidString, "answer": text]
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { completion(false); return }
        let tool = ["name": "ask_user", "namespace": "myterm", "output": String(decoding: data, as: UTF8.self)]
        let params: [String: Any] = ["threadId": threadID, "input": [String](), "toolOutput": tool]
        let message: [String: Any] = ["id": id.uuidString, "method": "turn/start", "params": params]
        send(id, message: (try? JSONSerialization.data(withJSONObject: message)).map { String(decoding: $0, as: UTF8.self) }, completion)
    }

    private func send(_ id: UUID, message: String?, _ completion: @escaping (Bool) -> Void) {
        guard !closed, let message else { completion(false); return }
        callbacks[id] = completion
        socket.send(.string(message)) { [weak self] error in
            if error != nil { DispatchQueue.main.async { self?.close() } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            if self?.callbacks[id] != nil { self?.close() }
        }
    }

    private func receive() {
        socket.receive { [weak self] result in
            DispatchQueue.main.async {
                guard let self, !self.closed else { return }
                let data: Data
                switch result {
                case .success(.string(let text)): data = Data(text.utf8)
                case .success(.data(let bytes)): data = bytes
                default: self.close(); return
                }
                guard let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    self.close(); return
                }
                if let pending = self.testReply, reply["id"] as? String == pending.id {
                    self.testReply = nil
                    pending.receive(reply)
                } else if let raw = reply["id"] as? String, let id = UUID(uuidString: raw),
                   let callback = self.callbacks.removeValue(forKey: id) {
                    callback(CodexCompletionMessage.accepted(reply, id: id))
                } else if reply["method"] as? String == "turn/completed",
                          let params = reply["params"] as? [String: Any],
                          params["threadId"] as? String == self.threadID { self.turnCompleted?() }
                if !self.closed { self.receive() }
            }
        }
    }
}
