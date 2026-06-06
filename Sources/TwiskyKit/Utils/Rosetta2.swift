import Foundation

public final class Rosetta2 {
    public static func isRosettaInstalled() -> Bool {
        #if arch(arm64)
            return true
        #else
            return false
        #endif
      }

    public static func installRosetta() async throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/softwareupdate")
        process.arguments = ["--install-rosetta", "--agree-to-license"]

        try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { proc in
                if proc.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: RosettaError.installationFailed)
                }
            }
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    public enum RosettaError: Error, LocalizedError {
        case installationFailed

        public var errorDescription: String? {
            switch self {
            case .installationFailed: "Failed to install Rosetta 2"
            }
        }
    }
}
