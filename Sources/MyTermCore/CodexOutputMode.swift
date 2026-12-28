import Foundation

public enum CodexOutputMode: String {
    case direct
    case remoteFile = "remote_file"
    case remoteSummary = "remote_summary"

    public static let instructions = """
    Keep large logs, traces, training, build and batch output on the SSH host. For existing logs, \
    filter and aggregate on the host, returning only small relevant findings. Never dump whole \
    large files into stdout. For new verbose commands use output_mode=remote_file (path only) or \
    remote_summary (path, byte and newline counts) when authorized to write logs. Both create a \
    private directory under remote $HOME and retain output.log there. Use direct for short results. \
    If a finished job has unnecessary pages, call discard_output once instead of draining them. \
    Report omitted data; do not claim complete coverage. Do not download files unless requested.
    """

    /// Build before approval. The approved command, including redirections,
    /// must be exactly the command sent to ssh. No caller-supplied log paths.
    public func prepare(_ command: String, maximumBytes: Int) throws -> String {
        try CodexExecutionPolicy.validate(command, maximumBytes: maximumBytes)
        guard self != .direct else { return command }
        let directory = "myterm-log-" + UUID().uuidString.lowercased()
        let quoted = "'" + command.replacingOccurrences(of: "'", with: "'\\''") + "'"
        let summary = self == .remoteSummary
            ? #"LC_ALL=C wc -lc < "$log" | awk '{print "newlines=" $1, "bytes=" $2}'"#
            : ""
        let script = """
        (
        case "$HOME" in /*) ;; *) exit 125 ;; esac
        dir="$HOME/\(directory)"
        (umask 077 && mkdir "$dir") || exit 125
        log="$dir/output.log"
        (umask 077 && : > "$log") || exit 125
        printf 'remote_log=%s\\n' "$log"
        "${SHELL:-/bin/sh}" -c \(quoted) >>"$log" 2>&1
        status_code=$?
        \(summary)
        exit "$status_code"
        )
        """
        try CodexExecutionPolicy.validate(script, maximumBytes: maximumBytes)
        return script
    }
}
