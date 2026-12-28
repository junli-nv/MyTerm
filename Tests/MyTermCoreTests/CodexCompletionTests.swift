import Foundation
import MyTermCore

func checkCodexCompletionProtocol() throws {
    let thread = UUID().uuidString, request = UUID()
    let prompt = CodexConnection.sessionPrompt(id: UUID(), execute: true)
    checkEqual(prompt.contains(CodexCommandPolicy.origin), true)
    checkEqual(prompt.contains("Do not execute commands or change files."), false)
    checkEqual(prompt.contains(CodexCommandPolicy.continuity), true)
    var page: [String: Any] = ["job_id": UUID().uuidString, "command": "private",
        "state": "completed", "output": "timeout", "exit_code": 124,
        "all_retained_output_delivered": true, "can_execute_next_command": true]
    checkEqual(CodexCommandPolicy.nextAction(for: page), "continue")
    page["remote_process_state"] = "unknown"
    checkEqual(CodexCommandPolicy.nextAction(for: page), "verify_and_continue")
    page["all_retained_output_delivered"] = false
    checkEqual(CodexCommandPolicy.nextAction(for: page), "read_next_page")
    let json = try CodexCompletionMessage.encode(id: request, threadID: thread, result: page)
    let rpc = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
    checkEqual(rpc?["method"] as? String, "turn/start")
    let params = rpc?["params"] as? [String: Any]
    checkEqual(params?["threadId"] as? String, thread)
    checkEqual(params?["input"] as? [String], [])
    let tool = params?["toolOutput"] as? [String: String]
    checkEqual(tool?["namespace"], "myterm")
    checkEqual(tool?["output"]?.contains("timeout"), true)
    checkEqual(json.contains("private"), false)
    let transfer: [String: Any] = ["job_id": UUID().uuidString, "state": "failed", "operation": "download",
        "partial": true, "failed_items": 1, "current_file": "/private/source", "error": "private failure",
        "failures": [["local_path": "/private/destination"]], "output": "private contents"]
    let event = try CodexCompletionMessage.encode(id: request, threadID: thread, result: transfer)
    checkEqual(event.contains("transfer_status"), true)
    checkEqual(event.contains("failed_items"), true)
    checkEqual(event.contains("private"), false)
    let reply: [String: Any] = ["id": request.uuidString, "result": ["turn": ["id": "turn-A"]]]
    checkEqual(CodexCompletionMessage.accepted(reply, id: request), true)
    checkEqual(CodexCompletionMessage.accepted(reply, id: UUID()), false)
    page["user_stopped"] = true
    checkEqual(CodexCommandPolicy.nextAction(for: page), "wait_for_user")
    checkThrows(try CodexCompletionMessage.encode(id: request, threadID: thread, result: page))
    page["user_stopped"] = false
    page["state"] = "running"
    checkThrows(try CodexCompletionMessage.encode(id: request, threadID: thread, result: page))
}
