import Foundation
import IOKit
import IOKit.graphics

/// Detects GPU information on macOS via IOKit.
public actor GPUDetector {
    public init() {}

    /// Detect the primary GPU on the system.
    public func detect() throws -> GPUInfo {
        let ioService = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOAccelerator"))
        guard ioService != 0 else {
            throw TwiskyError.gpuDetectionFailed("No GPU found via IOService")
        }
        defer { IOObjectRelease(ioService) }

        var chipName: String = "Unknown"
        var vendorName: String = "Unknown"
        var family: String = "Unknown"
        var unifiedMemory: Bool = true

        // Try to get device info
        if let deviceDict = getDeviceProperties(ioService) {
            chipName = deviceDict["device-name"] ?? "Unknown"
            vendorName = deviceDict["vendor"] ?? "Unknown"
            family = deviceDict["family"] ?? "Unknown"
        }

        // Check for unified memory (Apple Silicon) using sysctlbyname
        if let modelString = getSysctlString(name: "hw.model") {
            unifiedMemory = modelString.contains("Mac") && (modelString.contains("M1") || modelString.contains("M2") || modelString.contains("M3") || modelString.contains("M4"))
        }

        return GPUInfo(
            chipName: chipName,
            vendorName: vendorName,
            family: family,
            unifiedMemory: unifiedMemory
        )
    }

    /// Get a string value from sysctl.
    private func getSysctlString(name: String) -> String? {
        var size = 0
        Darwin.sysctlbyname(name, nil, &size, nil, 0)
        guard size > 0 else { return nil }

        var buffer = [CChar](repeating: 0, count: size)
        if Darwin.sysctlbyname(name, &buffer, &size, nil, 0) == 0 {
            let truncated = Array(buffer.prefix(while: { $0 != 0 }))
            let bytes = truncated.map { UInt8($0) }
            return String(bytes: bytes, encoding: .utf8)
        }
        return nil
    }

    /// Get device properties from IOService.
    private func getDeviceProperties(_ service: io_service_t) -> [String: String]? {
        let keys: [String] = ["device-name", "vendor", "family"]
        var result: [String: String] = [:]

        for key in keys {
            let cfKey = key as CFString
            if let cfValue = IORegistryEntryCreateCFProperty(service, cfKey, kCFAllocatorDefault, 0).takeUnretainedValue() as? String {
                result[key] = cfValue
            }
        }

        return result.isEmpty ? nil : result
    }
}

/// Information about a GPU.
public struct GPUInfo: Sendable {
    public let chipName: String
    public let vendorName: String
    public let family: String
    public let unifiedMemory: Bool

    /// Human-readable GPU description.
    public var description: String {
        if chipName != "Unknown" {
            return "\(vendorName) \(chipName)"
        }
        return family
    }
}
