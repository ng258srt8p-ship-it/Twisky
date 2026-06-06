import Foundation

/// A log sink that writes entries to a file on disk.
/// Appends to the file, flushing after each write to ensure durability.
/// Path: ~/Library/Logs/Twisky/twisky.log
public final class FileLogSink: LogSink {
    private let fileHandle: FileHandle
    private let lock = NSLock()

    /// Path to the log file on disk.
    public static var logFilePath: String {
        let logsDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)
            .first!
            .appendingPathComponent("Logs")
            .appendingPathComponent("Twisky")
        return logsDir.appendingPathComponent("twisky.log").path
    }

    public init() {
        let logsDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)
            .first!
            .appendingPathComponent("Logs")
            .appendingPathComponent("Twisky")

        try? FileManager.default.createDirectory(at: logsDir, withIntermediateDirectories: true)

        let logFile = logsDir.appendingPathComponent("twisky.log")

        // Create file if it doesn't exist
        if !FileManager.default.fileExists(atPath: logFile.path) {
            try? Data().write(to: logFile, options: .atomic)
        }

        // Open for appending
        fileHandle = try! FileHandle(forWritingTo: logFile)
        try? fileHandle.seekToEnd()
    }

    public func write(_ entry: LogEntry) {
        let logLine = entry.formattedWithSource + "\n"
        guard let data = logLine.data(using: .utf8) else { return }

        lock.lock()
        defer { lock.unlock() }

        fileHandle.write(data)
        try? fileHandle.synchronize()
    }
}
