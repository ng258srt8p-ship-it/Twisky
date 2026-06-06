import Foundation

public final class GPUDetector {
    public struct GPUInfo: Sendable {
        public let chipName: String
        public let metalFamily: String
        public let unifiedMemoryGB: Double

        public var description: String {
            "\(chipName) (\(String(format: "%.0f", unifiedMemoryGB)) GB unified, Metal \(metalFamily)"
        }
    }

    public static func detect() async -> GPUInfo {
        twiskyLogger.info("Starting GPU detection")

        let chip = sysctl("machdep.cpu.brand_string")
        let metal = sysctl("hw.optional.metal_family")
        let mem = sysctl("hw.memsize")

        var chipName = chip.trimmingCharacters(in: .whitespacesAndNewlines)
        if chipName.isEmpty { chipName = "Apple Silicon" }

        let metalFamily: String
        switch metal.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "1": metalFamily = "Apple 7"
        case "2": metalFamily = "Apple 8"
        case "3": metalFamily = "Apple 9"
        default: metalFamily = "3 (Apple 7+)"
        }

        let memGB: Double = {
            let str = mem.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let bytes = UInt64(str) else { return 0 }
            return Double(bytes) / 1_000_000_000
        }()

        let info = GPUInfo(
            chipName: chipName,
            metalFamily: metalFamily,
            unifiedMemoryGB: memGB
        )
        twiskyLogger.info("GPU detected: \(info.description)")
        return info
    }

    private static func sysctl(_ name: String) -> String {
        twiskyLogger.debug("Querying sysctl: \(name)")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/sysctl")
        process.arguments = ["-n", name]
        let pipe = Pipe()
        process.standardOutput = pipe

        do {
            try process.run()
          } catch {
            twiskyLogger.error("Failed to start sysctl for \(name): \(error)")
            return ""
          }
        process.waitUntilExit()

        let readData: Data?
        do {
            readData = try pipe.fileHandleForReading.readToEnd()
        } catch {
            twiskyLogger.warning("Failed to read sysctl output for \(name): \(error)")
            readData = nil
        }

        guard let data = readData,
              let text = String(data: data, encoding: .utf8) else {
            twiskyLogger.warning("Failed to read sysctl output for \(name)")
            return ""
         }

        if process.terminationStatus != 0 {
            twiskyLogger.warning("sysctl \(name) exited with status \(process.terminationStatus)")
            }

        return text
        }
}