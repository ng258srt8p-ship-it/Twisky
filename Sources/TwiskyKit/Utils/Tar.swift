import Foundation

public enum TarError: Error, LocalizedError {
    case executionFailed(String)

    public var errorDescription: String? {
        switch self {
        case .executionFailed(let message): "Tar operation failed: \(message)"
        }
    }
}

public class Tar {
    static let tarBinary: URL = URL(fileURLWithPath: "/usr/bin/tar")

    public static func tar(folder: URL, toURL: URL) throws {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = tarBinary
        process.arguments = ["-zcf", toURL.path, folder.path]
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0,
           let output = try? pipe.fileHandleForReading.readToEnd(),
           let outputString = String(data: output, encoding: .utf8) {
            throw TarError.executionFailed(outputString)
        }
    }

    public static func untar(tarBall: URL, toURL: URL) throws {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = tarBinary
        process.arguments = ["-xzf", tarBall.path, "-C", toURL.path]
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0,
           let output = try? pipe.fileHandleForReading.readToEnd(),
           let outputString = String(data: output, encoding: .utf8) {
            throw TarError.executionFailed(outputString)
        }
    }
}
