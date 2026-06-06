import Foundation

/// Represents a Wine bottle (prefix) in Twisky.
public struct Bottle: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public let createdAt: Date
    public var updatedAt: Date
    public var winVersion: WinVersion
    public var settings: BottleSettings
    public var icon: String?
    public var lastUsed: Date?

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        winVersion: WinVersion = .win10,
        settings: BottleSettings = BottleSettings(),
        icon: String? = nil,
        lastUsed: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.winVersion = winVersion
        self.settings = settings
        self.icon = icon
        self.lastUsed = lastUsed
    }

    /// Bottle directory name (sanitized name + UUID).
    public var directoryName: String {
        let sanitized = name.replacingOccurrences(of: "[^a-zA-Z0-9]", with: "_", options: .regularExpression)
        return "\(sanitized)_\(id.uuidString.prefix(8))"
    }

    /// Full path to the bottle's Wine prefix directory.
    public var prefixPath: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let twiskyDir = appSupport.appendingPathComponent("Twisky")
        let bottlesDir = twiskyDir.appendingPathComponent("bottles")
        return bottlesDir.appendingPathComponent(directoryName)
    }

    /// Whether this bottle has been initialized (wine prefix exists).
    public var isInitialized: Bool {
        return FileManager.default.fileExists(atPath: prefixPath.path)
    }

    /// Template types for bottle creation.
    public enum Template: String, Codable, Sendable {
        case standard
        case gaming
        case steam
    }
}

public extension Bottle {
    /// Wine version enum.
    enum WinVersion: String, Codable, Sendable, CaseIterable {
        case win7 = "win7"
        case win8 = "win8"
        case win81 = "win81"
        case win10 = "win10"
        case win11 = "win11"

        public var displayName: String {
            switch self {
            case .win7: return "Windows 7"
            case .win8: return "Windows 8"
            case .win81: return "Windows 8.1"
            case .win10: return "Windows 10"
            case .win11: return "Windows 11"
            }
        }
    }
}
