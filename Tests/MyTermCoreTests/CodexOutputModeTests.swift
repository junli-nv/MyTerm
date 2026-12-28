import Foundation
import MyTermCore

func checkRemoteLogModes() throws {
    let script = """
    printf '%s\\n' "it's local to the server"
    printf 'error\\n' >&2
    exit 7
    """
    checkEqual(try CodexOutputMode.direct.prepare(script, maximumBytes: 4096), script)
    checkThrows(try CodexOutputMode.remoteFile.prepare("echo a\r", maximumBytes: 4096))
    checkThrows(try CodexOutputMode.remoteFile.prepare(String(repeating: "a", count: 256), maximumBytes: 256))
    let home = FileManager.default.temporaryDirectory.appendingPathComponent("remote log \(UUID())")
    try FileManager.default.createDirectory(at: home, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: home) }
    for mode in [CodexOutputMode.remoteFile, .remoteSummary] {
        let command = try mode.prepare(script, maximumBytes: 4096)
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", command]
        process.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin", "SHELL": "/bin/sh"]
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        checkEqual(process.terminationStatus, 7)
        let path = String(output.prefix(while: { $0 != "\n" }).dropFirst("remote_log=".count))
        checkEqual(path.hasPrefix(home.path + "/myterm-log-"), true)
        let log = try String(contentsOfFile: path, encoding: .utf8)
        checkEqual(log, "it's local to the server\nerror\n")
        let stats = mode == .remoteSummary ? "newlines=2 bytes=\(log.utf8.count)\n" : ""
        checkEqual(output, "remote_log=\(path)\n" + stats)
    }
}
