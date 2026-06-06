import Foundation

/// Wrapper for running Winetricks commands within a Wine bottle prefix.
public actor Winetricks {
    private let processRunner: ProcessRunner
    private let wineInstaller: WineInstaller

    public init(
        processRunner: ProcessRunner = ProcessRunner(),
        wineInstaller: WineInstaller = WineInstaller()
    ) {
        self.processRunner = processRunner
        self.wineInstaller = wineInstaller
    }

    /// Find winetricks executable.
    private func findWinetricks() async throws -> URL {
        let paths = [
            "/opt/homebrew/bin/winetricks",
            "/usr/local/bin/winetricks",
        ]

        for path in paths {
            if FileManager.default.fileExists(atPath: path) {
                return URL(fileURLWithPath: path)
            }
        }

        // Try which
        let result = try await processRunner.run("which", args: ["winetricks"])
        if result.success, let path = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first {
            return URL(fileURLWithPath: String(path))
        }

        throw TwiskyError.winetricksNotInstalled
    }

    /// Run a Winetricks verb in a bottle.
    public func runVerb(bottle: Bottle, verb: String) async throws -> ProcessResult {
        let winetricksPath = try await findWinetricks()
        let winePath = try await wineInstaller.detectWine()
        let prefixDir = bottle.prefixPath

        let env: [String: String] = [
            "WINEPREFIX": prefixDir.path,
            "WINE": winePath.path,
            "WINEDEBUG": "-all",
        ]

        let result = try await processRunner.run(
            "\(winetricksPath.path)",
            args: [verb],
            environment: env,
            timeout: 600 // 10 minutes for long winetricks operations
        )

        if !result.success {
            throw TwiskyError.wineProcessFailed("winetricks \(verb)", exitCode: result.exitCode)
        }

        return result
    }

    /// Check if a Winetricks verb is installed (e.g., a DLL or font).
    public func hasVerb(bottle: Bottle, verb: String) async throws -> Bool {
        let winetricksPath = try await findWinetricks()
        let winePath = try await wineInstaller.detectWine()
        let prefixDir = bottle.prefixPath

        let env: [String: String] = [
            "WINEPREFIX": prefixDir.path,
            "WINE": winePath.path,
            "WINEDEBUG": "-all",
        ]

        let result = try await processRunner.run(
            "\(winetricksPath.path)",
            args: ["--info", verb],
            environment: env,
            timeout: 30
        )

        return result.success
    }
}
