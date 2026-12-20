import Foundation
import Darwin

/// Read only OpenSSH's own -E stream, never scrollback, banners or remote stdout.
/// The FIFO lives in the per-connection private directory and stores no log file.
final class SSHLoginDiagnostics {
    let path: String
    private let descriptor: Int32
    private let reader: DispatchSourceRead
    private var tail = Data()
    private let display: (String) -> Void

    init?(directory: URL, display: @escaping (String) -> Void) {
        let name = directory.appendingPathComponent("client-log").path
        guard mkfifo(name, 0o600) == 0 else { return nil }
        let fd = Darwin.open(name, O_RDWR | O_CLOEXEC | O_NONBLOCK | O_NOFOLLOW)
        guard fd >= 0 else { unlink(name); return nil }
        path = name
        descriptor = fd
        self.display = display
        reader = DispatchSource.makeReadSource(fileDescriptor: fd, queue: .main)
        reader.setEventHandler { [weak self] in self?.drain() }
        reader.setCancelHandler { Darwin.close(fd) }
        reader.resume()
    }

    private func drain() {
        var buffer = [UInt8](repeating: 0, count: 8192)
        for _ in 0..<16 {
            let count = Darwin.read(descriptor, &buffer, buffer.count)
            guard count > 0 else { break }
            tail.append(contentsOf: buffer.prefix(count))
            if tail.count > 8192 { tail.removeFirst(tail.count - 8192) }
            let text = String(decoding: buffer.prefix(count), as: UTF8.self)
            display(text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\n", with: "\r\n"))
        }
    }

    func exhaustedKeyAttempts() -> Bool {
        drain()
        return String(decoding: tail, as: UTF8.self).split(whereSeparator: { $0.isNewline }).contains {
            $0.hasPrefix("Received disconnect from ") && $0.hasSuffix(":2: Too many authentication failures")
        }
    }

    deinit {
        reader.cancel()
        unlink(path)
    }
}
