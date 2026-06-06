import Foundation

public struct BottleSettings: Codable, Sendable, Equatable, Hashable {
    public var windowsVersion: WinVersion = .win11
    public var retinaMode: Bool = true
    public var syncMode: SyncMode = .msync
    public var graphicsLayer: GraphicsLayer = .auto
    public var dxvk: Bool = false
    public var dxvkAsync: Bool = false
    public var dxvkHud: DXVKHUD = .off
    public var metalHud: Bool = false
    public var metalFX: Bool = false
    public var dxr: Bool = false
    public var avx: Bool = false
    public var buildVersion: String = "19045"

    public init(
        windowsVersion: WinVersion = .win11,
        retinaMode: Bool = true,
        syncMode: SyncMode = .msync,
        graphicsLayer: GraphicsLayer = .auto,
        dxvk: Bool = false,
        dxvkAsync: Bool = false,
        dxvkHud: DXVKHUD = .off,
        metalHud: Bool = false,
        metalFX: Bool = false,
        dxr: Bool = false,
        avx: Bool = false,
        buildVersion: String = "19045"
    ) {
        self.windowsVersion = windowsVersion
        self.retinaMode = retinaMode
        self.syncMode = syncMode
        self.graphicsLayer = graphicsLayer
        self.dxvk = dxvk
        self.dxvkAsync = dxvkAsync
        self.dxvkHud = dxvkHud
        self.metalHud = metalHud
        self.metalFX = metalFX
        self.dxr = dxr
        self.avx = avx
        self.buildVersion = buildVersion
    }
}

public struct Program: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var path: String
    public var iconPath: String?
    public var isGame: Bool
    public var steamAppID: String?
    public var dateAdded: Date
    public var lastLaunched: Date?
    public var settings: ProgramSettings?

    public init(
        id: UUID = UUID(),
        name: String,
        path: String,
        iconPath: String? = nil,
        isGame: Bool = false,
        steamAppID: String? = nil,
        dateAdded: Date = Date(),
        lastLaunched: Date? = nil,
        settings: ProgramSettings? = nil
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.iconPath = iconPath
        self.isGame = isGame
        self.steamAppID = steamAppID
        self.dateAdded = dateAdded
        self.lastLaunched = lastLaunched
        self.settings = settings
    }
}

public struct ProgramSettings: Codable, Equatable, Hashable, Sendable {
    public var graphicsLayer: GraphicsLayer = .auto
    public var metalFX: Bool = false
    public var envVars: [String: String] = [:]
    public var launchArgs: String = ""

    public init(
        graphicsLayer: GraphicsLayer = .auto,
        metalFX: Bool = false,
        envVars: [String: String] = [:],
        launchArgs: String = ""
    ) {
        self.graphicsLayer = graphicsLayer
        self.metalFX = metalFX
        self.envVars = envVars
        self.launchArgs = launchArgs
    }
}
