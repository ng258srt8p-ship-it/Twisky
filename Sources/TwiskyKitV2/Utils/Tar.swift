import Foundation

/// Wrapper for tar archive extraction.
public actor Tar {
    private let processRunner: ProcessRunner

    public init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Extract a tar.gz archive to a destination directory.
    public func extract(
        archiveURL: URL,
        destination: URL
    ) async throws {
        guard FileManager.default.fileExists(atPath: archiveURL.path) else {
            throw TwiskyError.fileNotFound(archiveURL.path)
        }

        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

        let result = try await processRunner.run(
            "tar",
            args: ["-xzf", archiveURL.path, "-C", destination.path],
            timeout: 300
        )

        if !result.success {
            throw TwiskyError.tarExtractionFailed(archiveURL.path, error: TwiskyError.processFailed(
                "tar -xzf",
                exitCode: result.exitCode,
                stdout: result.stdout,
                stderr: result.stderr
            ))
        }
    }

    /// Extract a tar.bz2 archive to a destination directory.
    public func extractBz2(
        archiveURL: URL,
        destination: URL
    ) async throws {
        guard FileManager.default.fileExists(atPath: archiveURL.path) else {
            throw TwiskyError.fileNotFound(archiveURL.path)
        }

        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

        let result = try await processRunner.run(
            "tar",
            args: ["-xjf", archiveURL.path, "-C", destination.path],
            timeout: 300
        )

        if !result.success {
            throw TwiskyError.tarExtractionFailed(archiveURL.path, error: TwiskyError.processFailed(
                "tar -xjf",
                exitCode: result.exitCode,
                stdout: result.stdout,
                stderr: result.stderr
            ))
        }
    }

    /// List contents of a tar.gz archive.
    public func listContents(archiveURL: URL) async throws -> [String] {
        guard FileManager.default.fileExists(atPath: archiveURL.path) else {
            throw TwiskyError.fileNotFound(archiveURL.path)
        }

        let result = try await processRunner.run(
            "tar",
            args: ["-tzf", archiveURL.path],
            timeout: 30
        )

        guard result.success else {
            throw TwiskyError.tarExtractionFailed(archiveURL.path, error: TwiskyError.processFailed(
                "tar -tzf",
                exitCode: result.exitCode,
                stdout: result.stdout,
                stderr: result.stderr
            ))
        }

        return result.stdout.components(separatedBy: .newlines).filter { !$0.isEmpty }
    }
}
