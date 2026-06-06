import Foundation

/// Runs Wine processes for a given bottle.
public actor WineProcess {
    private let wineInstaller: WineInstaller
    private let processRunner: ProcessRunner

    public init(wineInstaller: WineInstaller, processRunner: ProcessRunner = ProcessRunner()) {
        self.wineInstaller = wineInstaller
        self.processRunner = processRunner
    }

    /// Run a Wine process for a bottle.
    public func run(
        bottle: Bottle,
        exePath: String,
        args: [String] = [],
        environment: [String: String]? = nil,
        timeout: TimeInterval = 300
    ) async throws -> WineProcessResult {
        let winePath = try await wineInstaller.detectWine()
        let prefixDir = bottle.prefixPath

        var env: [String: String] = [
            "WINEPREFIX": prefixDir.path,
            "WINEDEBUG": "-all",
            "WINEDLLPATH": winePath.deletingLastPathComponent().path,
        ]

        if let customEnv = environment {
            env.merge(customEnv) { _, new in new }
        }

        let wineArgs = [exePath] + args
        let result = try await processRunner.run(
            "\(winePath.path)",
            args: wineArgs,
            environment: env,
            workingDirectory: prefixDir,
            timeout: timeout
        )

        return WineProcessResult(
            success: result.success,
            exitCode: result.exitCode,
            stdout: result.stdout,
            stderr: result.stderr
        )
    }
}

/// Result of a Wine process execution.
public struct WineProcessResult: Sendable {
    public let success: Bool
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String
}
