import Foundation

/// Represents a game found in a Steam library.
public struct SteamGame: Identifiable, Codable, Sendable, Hashable {
    public let id: String // appid
    public var name: String
    public var installDir: String
    public var installPath: String?
    public var lastPlayed: Date?
    public var playtimeForever: Int // minutes
    public var hasShortcut: Bool
    public var iconURL: String?
    public var apiType: APIType?

    public init(
        id: String,
        name: String,
        installDir: String,
        installPath: String? = nil,
        lastPlayed: Date? = nil,
        playtimeForever: Int = 0,
        hasShortcut: Bool = false,
        iconURL: String? = nil,
        apiType: APIType? = nil
    ) {
        self.id = id
        self.name = name
        self.installDir = installDir
        self.installPath = installPath
        self.lastPlayed = lastPlayed
        self.playtimeForever = playtimeForever
        self.hasShortcut = hasShortcut
        self.iconURL = iconURL
        self.apiType = apiType
    }

    /// API type detected from DLL files in the game directory.
    public enum APIType: String, Codable, Sendable {
        case d3dmetal
        case dxvk
        case d3d9
        case vulkan
        case opengl
        case unknown
    }
}
