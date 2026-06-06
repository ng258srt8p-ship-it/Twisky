import Foundation
#if canImport(os)
import os
#endif

// MARK: - Log Entry

/// A single log entry with timestamp, level, message, and source location.
public struct LogEntry: Sendable, Identifiable {
    public let id: UUID
    public let timestamp: Date
    public let level: Level
    public let message: String
    public let file: String
    public let line: Int
    public let function: String
    public let module: String

    public enum Level: String, Sendable, Comparable {
        case debug
        case info
        case warning
        case error

        public static func < (lhs: Level, rhs: Level) -> Bool {
            let order: [Level: Int] = [.debug: 0, .info: 1, .warning: 2, .error: 3]
            return (order[lhs] ?? 0) < (order[rhs] ?? 0)
        }
    }

    public var formatted: String {
        let time = timestamp.formatted(date: .abbreviated, time: .standard)
        return "[\(time)] [\(level.rawValue.uppercased())] \(module): \(message)"
    }

    public var formattedWithSource: String {
        let fileName = (file as NSString).lastPathComponent
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
        return "[\(formatter.string(from: timestamp))] [\(level.rawValue.uppercased())] [\(fileName):\(line)] \(function) - \(message)"
    }

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        level: Level,
        message: String,
        file: String = #file,
        line: Int = #line,
        function: String = #function,
        module: String = "TwiskyKit"
    ) {
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.message = message
        self.file = file
        self.line = line
        self.function = function
        self.module = module
    }
}

// MARK: - Log Sink Protocol

/// A sink receives log entries and handles where they go (file, memory, os.Logger, etc.).
public protocol LogSink: Sendable {
    func write(_ entry: LogEntry)
}

// MARK: - Logger Class

/// Unified logging system with multiple sinks.
/// Uses NSLock for thread safety — safe to call from any context without await.
/// Replaces both V1's TwiskyLogger (@unchecked Sendable with no os.Logger)
/// and V2's Logger actor (in-memory only, shadows os.Logger).
public final class Logger: @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [LogEntry] = []
    private let maxEntries = 5000
    private let sinks: [any LogSink]

    public init(sinks: [any LogSink] = []) {
        self.sinks = sinks
    }

    public func debug(_ message: String, file: String = #file, line: Int = #line, function: String = #function, module: String = "TwiskyKit") {
        log(.debug, message, file: file, line: line, function: function, module: module)
    }

    public func info(_ message: String, file: String = #file, line: Int = #line, function: String = #function, module: String = "TwiskyKit") {
        log(.info, message, file: file, line: line, function: function, module: module)
    }

    public func warning(_ message: String, file: String = #file, line: Int = #line, function: String = #function, module: String = "TwiskyKit") {
        log(.warning, message, file: file, line: line, function: function, module: module)
    }

    public func error(_ message: String, file: String = #file, line: Int = #line, function: String = #function, module: String = "TwiskyKit") {
        log(.error, message, file: file, line: line, function: function, module: module)
    }

    private func log(_ level: LogEntry.Level, _ message: String, file: String, line: Int, function: String, module: String) {
        let entry = LogEntry(
            timestamp: Date(),
            level: level,
            message: message,
            file: file,
            line: line,
            function: function,
            module: module
        )

        // Store in ring buffer (thread-safe via NSLock)
        lock.lock()
        entries.append(entry)
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
        lock.unlock()

        // Forward to all sinks (fire-and-forget — sinks handle their own concurrency)
        for sink in sinks {
            sink.write(entry)
        }
    }

    /// Get recent log entries for UI display.
    public func entries() -> [LogEntry] {
        lock.lock()
        defer { lock.unlock() }
        entries
    }

    /// Clear all log entries.
    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        entries.removeAll()
    }
}

// MARK: - Global Logger Singleton

/// Global logger instance used throughout the codebase.
public let twiskyLogger = Logger()
