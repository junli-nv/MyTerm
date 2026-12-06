import Foundation
import Darwin

/// Own the read descriptor on one worker. A multiplexed SSH master can retain
/// its write end after the per-command client exits; EOF is not a job lifetime.
enum CodexCommandOutput {
    static func drain(_ pipe: Pipe, process: Process, cancelled: () -> Bool,
                      consume: (ArraySlice<UInt8>) -> Void) -> String? {
        let handle = pipe.fileHandleForReading
        let descriptor = handle.fileDescriptor
        defer { try? handle.close() }
        let flags = fcntl(descriptor, F_GETFL)
        guard flags >= 0, fcntl(descriptor, F_SETFL, flags | O_NONBLOCK) == 0 else {
            while process.isRunning { Thread.sleep(forTimeInterval: 0.05) }
            return "output_read_error"
        }
        var buffer = [UInt8](repeating: 0, count: 16384)
        var ended = false
        var exitObserved: TimeInterval?
        var error: String?
        while true {
            let running = process.isRunning
            let now = ProcessInfo.processInfo.systemUptime
            if !running && exitObserved == nil { exitObserved = now }
            if ended && !running { return error }
            // Drain already available output, then release the pipe even if a
            // remote command/descendant still holds it. Never close it from a
            // concurrent canceller: a blocked read can outlive/reuse that fd.
            if let exitObserved, now - exitObserved >= (cancelled() ? 0.25 : 1) {
                return error ?? (ended ? nil : "output_drain_timeout")
            }
            if ended { Thread.sleep(forTimeInterval: 0.02); continue }
            var event = pollfd(fd: descriptor, events: Int16(POLLIN), revents: 0)
            let ready = poll(&event, 1, 50)
            if ready < 0 && errno == EINTR { continue }
            if ready < 0 { error = "output_read_error"; ended = true; continue }
            if ready == 0 { continue }
            let count = Darwin.read(descriptor, &buffer, buffer.count)
            if count > 0 { consume(buffer.prefix(count)); continue }
            if count < 0 && [EINTR, EAGAIN].contains(errno) { continue }
            if count < 0 { error = "output_read_error" }
            ended = true
        }
    }
}
