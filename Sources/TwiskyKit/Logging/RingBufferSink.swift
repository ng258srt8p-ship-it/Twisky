import Foundation

/// A log sink that maintains an in-memory ring buffer for UI display.
/// The oldest entries are discarded when the buffer exceeds maxEntries.
public final class RingBufferSink: @unchecked Sendable, LogSink {
    private var buffer: [LogEntry] = []
    private let maxEntries: Int
    private let lock = NSLock()

    public init(maxEntries: Int = 5000) {
        self.maxEntries = maxEntries
    }

    public func write(_ entry: LogEntry) {
        lock.lock()
        defer { lock.unlock() }
        buffer.append(entry)
        if buffer.count > maxEntries {
            buffer.removeFirst(buffer.count - maxEntries)
        }
    }

    /// Get all entries currently in the ring buffer.
    public func entries() -> [LogEntry] {
        lock.lock()
        defer { lock.unlock() }
        buffer
    }

    /// Clear all entries from the ring buffer.
    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        buffer.removeAll()
    }
}
