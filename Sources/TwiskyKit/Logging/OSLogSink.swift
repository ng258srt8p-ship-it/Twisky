import Foundation
#if canImport(os)
import os
#endif

/// A log sink that bridges entries to Apple's os.Logger system log.
/// This integrates Twisky's logging into the macOS unified logging system.
public final class OSLogSink: LogSink {
#if canImport(os)
    private let logger: os.Logger
#else
    private let _disabled: Bool = true
#endif

    public init(subsystem: String = "com.georgetozer.twisky", category: String = "TwiskyKit") {
#if canImport(os)
        self.logger = os.Logger(subsystem: subsystem, category: category)
#endif
    }

    public func write(_ entry: LogEntry) {
#if canImport(os)
        switch entry.level {
        case .debug:
            logger.debug("\(entry.message, privacy: .public)")
        case .info:
            logger.info("\(entry.message, privacy: .public)")
        case .warning:
            logger.warning("\(entry.message, privacy: .public)")
        case .error:
            logger.error("\(entry.message, privacy: .public)")
        }
#endif
    }
}
