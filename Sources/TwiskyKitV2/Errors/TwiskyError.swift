import Foundation

/// All errors that can occur in TwiskyKitV2.
public enum TwiskyError: LocalizedError {
    case bottleNotFound(id: String)
    case bottleAlreadyExists(id: String)
    case bottleCreationFailed(String)
    case wineNotInstalled
    case wineBootFailed(exitCode: Int32?)
    case wineProcessFailed(String, exitCode: Int32?)
    case steamNotInstalled(bottle: String)
    case steamScanFailed(String)
    case peInvalidFormat(String)
    case peOutOfBounds(String)
    case peCorrupt(String)
    case gpuDetectionFailed(String)
    case gptkDetectionFailed(String)
    case rosettaNotInstalled
    case winetricksNotInstalled
    case fileNotFound(String)
    case fileReadFailed(String, error: Error)
    case fileWriteFailed(String, error: Error)
    case jsonSerializationFailed(String, error: Error)
    case invalidURL(String)
    case networkFailed(String, error: Error)
    case processFailed(String, exitCode: Int32?, stdout: String, stderr: String)
    case invalidBottleSettings(String)
    case invalidProgram(String)
    case directoryCreationFailed(String, error: Error)
    case symlinkingFailed(String, error: Error)
    case tarExtractionFailed(String, error: Error)
    case unexpectedState(String)

    public var errorDescription: String? {
        switch self {
        case .bottleNotFound(let id):
            return "Bottle '\(id)' not found."
        case .bottleAlreadyExists(let id):
            return "Bottle '\(id)' already exists."
        case .bottleCreationFailed(let reason):
            return "Failed to create bottle: \(reason)"
        case .wineNotInstalled:
            return "Wine is not installed. Please install Wine via Homebrew or GPTK."
        case .wineBootFailed(let exitCode):
            if let code = exitCode {
                return "wineboot failed with exit code \(code)."
            }
            return "wineboot failed (unknown exit code)."
        case .wineProcessFailed(let process, let exitCode):
            if let code = exitCode {
                return "Wine process '\(process)' failed with exit code \(code)."
            }
            return "Wine process '\(process)' failed (unknown exit code)."
        case .steamNotInstalled(let bottle):
            return "Steam is not installed in bottle '\(bottle)'."
        case .steamScanFailed(let reason):
            return "Failed to scan Steam library: \(reason)"
        case .peInvalidFormat(let reason):
            return "Invalid PE format: \(reason)"
        case .peOutOfBounds(let reason):
            return "PE file bounds check failed: \(reason)"
        case .peCorrupt(let reason):
            return "PE file appears corrupt: \(reason)"
        case .gpuDetectionFailed(let reason):
            return "GPU detection failed: \(reason)"
        case .gptkDetectionFailed(let reason):
            return "GPTK detection failed: \(reason)"
        case .rosettaNotInstalled:
            return "Rosetta 2 is not installed. Please install Rosetta 2."
        case .winetricksNotInstalled:
            return "Winetricks is not installed. Please install via 'brew install winetricks'."
        case .fileNotFound(let path):
            return "File not found: \(path)"
        case .fileReadFailed(let path, let error):
            return "Failed to read file '\(path)': \(error.localizedDescription)"
        case .fileWriteFailed(let path, let error):
            return "Failed to write file '\(path)': \(error.localizedDescription)"
        case .jsonSerializationFailed(let description, let error):
            return "JSON serialization failed for \(description): \(error.localizedDescription)"
        case .invalidURL(let description):
            return "Invalid URL: \(description)"
        case .networkFailed(let description, let error):
            return "Network request failed for \(description): \(error.localizedDescription)"
        case .processFailed(let command, let exitCode, let stdout, let stderr):
            var message = "Process '\(command)' failed"
            if let code = exitCode {
                message += " (exit code \(code))"
            }
            message += "."
            if !stdout.isEmpty {
                message += " Stdout: \(stdout.prefix(200))"
            }
            if !stderr.isEmpty {
                message += " Stderr: \(stderr.prefix(200))"
            }
            return message
        case .invalidBottleSettings(let reason):
            return "Invalid bottle settings: \(reason)"
        case .invalidProgram(let reason):
            return "Invalid program: \(reason)"
        case .directoryCreationFailed(let path, let error):
            return "Failed to create directory '\(path)': \(error.localizedDescription)"
        case .symlinkingFailed(let source, let error):
            return "Failed to create symlink '\(source)': \(error.localizedDescription)"
        case .tarExtractionFailed(let path, let error):
            return "Failed to extract tar archive '\(path)': \(error.localizedDescription)"
        case .unexpectedState(let reason):
            return "Unexpected state: \(reason)"
        }
    }
}
