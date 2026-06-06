import Foundation

/// Manages Rosetta 2 detection and installation on Apple Silicon Macs.
public actor Rosetta2 {
    private let processRunner: ProcessRunner

    public init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Check if Rosetta 2 is installed.
    public func isInstalled() async throws -> Bool {
        // Check if /Library/Apple/usr/bin/oahpreflight exists
        if FileManager.default.fileExists(atPath: "/Library/Apple/usr/bin/oahpreflight") {
            return true
        }

        // Check via softwareupdate
        let result = try await processRunner.run("softwareupdate", args: ["--list"])
        if result.success {
            return result.stdout.contains("Rosetta")
        }

        return false
    }

    /// Install Rosetta 2 if not already installed.
    public func install() async throws {
        if try await isInstalled() {
            return
        }

        let result = try await processRunner.run("softwareupdate", args: ["--install-rosetta", "--agree-to-license"])
        guard result.success else {
            throw TwiskyError.rosettaNotInstalled
        }
    }
}
