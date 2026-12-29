import Foundation

/// Background output belongs to a tool, never to a synthetic user message.
public enum CodexCompletionMessage {
    public static func encode(id: UUID, threadID: String, result: [String: Any]) throws -> String {
        guard UUID(uuidString: threadID) != nil,
              let job = result["job_id"] as? String, UUID(uuidString: job) != nil,
              let state = result["state"] as? String,
              ["completed", "failed", "cancelled", "timed_out", "rejected"].contains(state),
              result["user_stopped"] as? Bool != true else {
            throw ConfigurationError.invalid("Invalid background result")
        }
        // Keep command text, user rationale, credentials and transport metadata
        // out of the envelope. Output is a bounded, untrusted command page.
        let transfer = ["upload", "download"].contains(result["operation"] as? String ?? "")
        let fields: Set<String> = transfer ? [
            "job_id", "state", "cancel_reason", "operation", "total_items", "completed_items", "skipped_items",
            "failed_items", "failures_truncated", "partial", "total_bytes", "processed_bytes",
            "transferred_bytes", "resumed_bytes", "next_action"
        ] : ["job_id", "state", "cancel_reason", "output", "exit_code", "timed_out",
            "remote_process_state", "next_offset", "total_bytes", "truncated", "incomplete",
            "incomplete_reason", "output_complete", "all_retained_output_delivered",
            "output_mode", "can_execute_next_command", "next_action"]
        let page = try JSONSerialization.data(withJSONObject: result.filter { fields.contains($0.key) })
        let tool = ["name": transfer ? "transfer_status" : "command_status", "namespace": "myterm",
                    "output": String(decoding: page, as: UTF8.self)]
        let params: [String: Any] = ["threadId": threadID, "input": [String](), "toolOutput": tool]
        let message: [String: Any] = ["id": id.uuidString, "method": "turn/start", "params": params]
        return String(decoding: try JSONSerialization.data(withJSONObject: message), as: UTF8.self)
    }

    public static func accepted(_ reply: [String: Any], id: UUID) -> Bool {
        guard reply["id"] as? String == id.uuidString, reply["error"] == nil,
              let result = reply["result"] as? [String: Any],
              let turn = result["turn"] as? [String: Any],
              let turnID = turn["id"] as? String else { return false }
        return !turnID.isEmpty
    }
}
