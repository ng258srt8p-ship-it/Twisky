import Foundation

/// Detects GPTK (Game Porting Toolkit) installations on the system.
public enum GPTKDetector {
    /// Possible GPTK paths to check.
    private static let gptkPaths = [
        "/opt/gptk",
        "/opt/whisky-gptk",
    ]

    /// Detect GPTK installation and return version info.
    public static func detect() -> GPTKVersion? {
        for path in gptkPaths {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: path) {
                return GPTKVersion(path: url, name: url.lastPathComponent)
            }
        }
        return nil
    }

    /// Check if GPTK is installed.
    public static func isInstalled() -> Bool {
        detect() != nil
    }

    /// GPTK version info.
    public struct GPTKVersion: Sendable {
        public let path: URL
        public let name: String
        public let d3dmetal: Bool
        public let metalfx: Bool

        public init(path: URL, name: String) {
            self.path = path
            self.name = name
            self.d3dmetal = Self.detectD3DMetal(in: path)
            self.metalfx = Self.detectMetalFX(in: path)
        }

        /// Check for D3DMetal binary.
        private static func detectD3DMetal(in path: URL) -> Bool {
            let d3dmetalPath = path.appendingPathComponent("bin/d3dmigoto")
            return FileManager.default.fileExists(atPath: d3dmetalPath.path)
        }

        /// Check for MetalFX binary.
        private static func detectMetalFX(in path: URL) -> Bool {
            let metalfxPath = path.appendingPathComponent("bin/metalfx")
            return FileManager.default.fileExists(atPath: metalfxPath.path)
        }
    }
}
