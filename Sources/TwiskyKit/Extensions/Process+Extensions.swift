import Foundation

public extension Process {
    @discardableResult
    static func runAsync(
        url: URL,
        arguments: [String] = [],
        environment: [String: String]? = nil
    ) throws -> Process {
        let process = Process()
        process.executableURL = url
        process.arguments = arguments

        if let environment {
            var env = ProcessInfo.processInfo.environment
            for (key, value) in environment {
                env[key] = value
            }
            process.environment = env
        }

        try process.run()
        return process
    }

    static func runAndWait(
        url: URL,
        arguments: [String] = [],
        environment: [String: String]? = nil
    ) throws {
        let process = try runAsync(url: url, arguments: arguments, environment: environment)
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            throw ProcessError.nonZeroExit(process.terminationStatus)
        }
    }

    enum ProcessError: Error, LocalizedError {
        case nonZeroExit(Int32)

        public var errorDescription: String? {
            switch self {
            case .nonZeroExit(let code): "Process exited with code \(code)"
            }
        }
    }
}
