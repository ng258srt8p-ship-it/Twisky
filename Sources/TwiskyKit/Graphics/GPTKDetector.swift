import Foundation

public struct GPTKInfo: Sendable {
    public let path: String
    public let version: String?
    public let hasD3DMetal: Bool
    public let hasMetalFX: Bool

    public var description: String {
        "Game Porting Toolkit \(version ?? "unknown") at \(path)"
    }
}

public enum GPTKDetectionError: Error, LocalizedError {
    case notInstalled

    public var errorDescription: String? {
        "Game Porting Toolkit is not installed"
    }
}

public final class GPTKDetector {
    public static func detect() throws -> GPTKInfo {
        twiskyLogger.info("Detecting GPTK installation")
        let candidatePaths = [
            "/Applications/Game Porting Toolkit.app",
            "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/usr/lib/game_porting_toolkit",
            "/opt/homebrew/share/game-porting-toolkit",
        ]

        for path in candidatePaths {
            let url = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: path) else { continue }

            twiskyLogger.debug("Found GPTK at: \(path)")

            let version = extractVersion(from: url)
            let hasD3DMetal = checkD3DMetal(at: url)
            let hasMetalFX = checkMetalFX()

            twiskyLogger.info("GPTK detected: version=" + (version ?? "unknown") + ", d3dmetal=" + "\(hasD3DMetal), metalfx=" + "\(hasMetalFX)")

            return GPTKInfo(
                path: path,
                version: version,
                hasD3DMetal: hasD3DMetal,
                hasMetalFX: hasMetalFX
            )
        }

        twiskyLogger.warning("GPTK not installed")
        throw GPTKDetectionError.notInstalled
    }

    public static func isInstalled() -> Bool {
        (try? detect()) != nil
    }

    private static func extractVersion(from url: URL) -> String? {
        let plistPath = url.appendingPathComponent("Contents/Info.plist").path
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: plistPath)),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let dict = plist as? [String: Any],
              let version = dict["CFBundleShortVersionString"] as? String
        else {
            return nil
        }
        return version
    }

    private static func checkD3DMetal(at url: URL) -> Bool {
        let dylibPath: String
        if url.path.hasSuffix(".app") {
            dylibPath = url.appendingPathComponent("Contents/Resources/d3d/d3d12.dylib").path
        } else {
            dylibPath = url.appendingPathComponent("d3d/d3d12.dylib").path
        }
        return FileManager.default.fileExists(atPath: dylibPath)
    }

    private static func checkMetalFX() -> Bool {
        let metalFXLibraries = [
            "/System/Library/Frameworks/MetalFX.framework",
            "/Library/Apple/System/Library/Frameworks/MetalFX.framework",
        ]
        return metalFXLibraries.contains { FileManager.default.fileExists(atPath: $0) }
    }
}
