import Foundation

/// Detects and manages Wine installation on the system.
public actor WineInstaller {
    private let processRunner: ProcessRunner

    public init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Possible Wine executable paths to check.
    private let winePaths = [
        "/opt/homebrew/bin/wine",
        "/opt/homebrew/bin/wine64",
        "/usr/local/bin/wine",
        "/usr/local/bin/wine64",
        "/opt/gptk/bin/wine",
        "/opt/gptk/bin/wine64",
    ]

    /// GPTK prefix paths.
    private let gptkPaths = [
        "/opt/gptk",
        "/opt/whisky-gptk",
    ]

    /// Detect Wine executable path.
    public func detectWine() async throws -> URL {
        for path in winePaths {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: path) {
                return url
            }
        }

        // Check if wine is in PATH via which
        let whichResult = try? await processRunner.run("which", args: ["wine"])
        if let result = whichResult, result.success, let winePath = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first {
            return URL(fileURLWithPath: String(winePath))
        }

        throw TwiskyError.wineNotInstalled
    }

    /// Detect GPTK installation.
    public func detectGPTK() throws -> URL {
        for path in gptkPaths {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: path) {
                return url
            }
        }
        throw TwiskyError.gptkDetectionFailed("No GPTK installation found at known paths")
    }

    /// Check if Wine is installed.
    public func isWineInstalled() async -> Bool {
        do {
            _ = try await detectWine()
            return true
        } catch {
            return false
        }
    }

    /// Get Wine version string.
    public func getWineVersion() async throws -> String {
        let winePath = try await detectWine()
        let result = try await processRunner.run("\(winePath.path)", args: ["--version"])
        guard result.success else {
            throw TwiskyError.wineProcessFailed("wine --version", exitCode: result.exitCode)
        }
        return result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Initialize a Wine prefix for a bottle.
    /// Creates the prefix directory and runs wineboot to initialize it.
    public func initializePrefix(bottle: Bottle) async throws {
        let prefixDir = bottle.prefixPath
        try FileManager.default.createDirectory(at: prefixDir, withIntermediateDirectories: true)

        let winePath = try await detectWine()
        let env: [String: String] = [
            "WINEPREFIX": prefixDir.path,
            "WINEDEBUG": "-all",
        ]

        // Run wineboot to initialize the prefix
        let result = try await processRunner.run(
            "\(winePath.path)",
            args: ["wineboot", "--init"],
            environment: env,
            workingDirectory: prefixDir,
            timeout: 120
        )

        guard result.success else {
            throw TwiskyError.wineBootFailed(exitCode: result.exitCode)
        }

        // Set Windows version
        try await setWinVersion(bottle, winePath: winePath, prefixDir: prefixDir)
    }

    /// Set the Windows version for a bottle's prefix.
    private func setWinVersion(_ bottle: Bottle, winePath: URL, prefixDir: URL) async throws {
        let env: [String: String] = [
            "WINEPREFIX": prefixDir.path,
            "WINEDEBUG": "-all",
        ]

        let result = try await processRunner.run(
            "\(winePath.path)",
            args: ["winecfg", "-v", bottle.winVersion.rawValue],
            environment: env,
            workingDirectory: prefixDir,
            timeout: 30
        )

        // Non-zero exit code for winecfg -v is sometimes expected, ignore errors
        if !result.success {
            twiskyLogger.warning("winecfg -v failed for \(bottle.name): \(result.stderr.prefix(100))", module: "WineInstaller")
        }
    }
}
