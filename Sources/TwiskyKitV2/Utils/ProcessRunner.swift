import Foundation

/// A lightweight wrapper around Process for running shell commands.
public actor ProcessRunner {
    public init() {}

    /// Run a command and return combined stdout+stderr.
    public func run(
        _ command: String,
        args: [String] = [],
        environment: [String: String]? = nil,
        workingDirectory: URL? = nil,
        timeout: TimeInterval = 300
    ) async throws -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", "\(command) \(args.map { ShellHelper.quote($0) }.joined(separator: " "))"]

        if let env = environment {
            process.environment = env
        }
        if let wd = workingDirectory {
            process.currentDirectoryURL = wd
        }

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()

        let stdoutData = try stdoutPipe.fileHandleForReading.readToEnd() ?? Data()
        let stderrData = try stderrPipe.fileHandleForReading.readToEnd() ?? Data()

        let stdout = String(decoding: stdoutData, as: UTF8.self)
        let stderr = String(decoding: stderrData, as: UTF8.self)

        let startTime = Date()
        while process.isRunning {
            if Date().timeIntervalSince(startTime) > timeout {
                process.terminate()
                throw TwiskyError.processFailed(command, exitCode: nil, stdout: stdout, stderr: "Timed out after \(timeout)s")
            }
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        }

        let exitCode = process.terminationStatus
        return ProcessResult(exitCode: exitCode, stdout: stdout, stderr: stderr)
    }

    /// Run a command and return whether it succeeded.
    public func runSucceeds(
        _ command: String,
        args: [String] = [],
        environment: [String: String]? = nil,
        workingDirectory: URL? = nil
    ) async throws -> Bool {
        let result = try await run(command, args: args, environment: environment, workingDirectory: workingDirectory)
        return result.success
    }
}

/// Result of running a process.
public struct ProcessResult: Sendable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String

    public var success: Bool { exitCode == 0 }

    public var combinedOutput: String { stdout + stderr }
}

