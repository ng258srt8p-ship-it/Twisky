import Foundation

/// Settings for a Wine bottle.
public struct BottleSettings: Codable, Sendable, Hashable {
    public var graphics: GraphicsSettings
    public var wine: WineSettings
    public var performance: PerformanceSettings

    public init(
        graphics: GraphicsSettings = GraphicsSettings(),
        wine: WineSettings = WineSettings(),
        performance: PerformanceSettings = PerformanceSettings()
    ) {
        self.graphics = graphics
        self.wine = wine
        self.performance = performance
    }

    public static func == (lhs: BottleSettings, rhs: BottleSettings) -> Bool {
        return lhs.graphics == rhs.graphics
            && lhs.wine == rhs.wine
            && lhs.performance == rhs.performance
    }
}

/// Graphics-related bottle settings.
public struct GraphicsSettings: Codable, Sendable, Hashable {
    public var graphicsLayer: GraphicsLayer
    public var resolutionWidth: Double
    public var resolutionHeight: Double
    public var frameDropsEnabled: Bool
    public var metalFXEnabled: Bool

    public init(
        graphicsLayer: GraphicsLayer = .auto,
        resolutionWidth: Double = 1280,
        resolutionHeight: Double = 720,
        frameDropsEnabled: Bool = false,
        metalFXEnabled: Bool = false
    ) {
        self.graphicsLayer = graphicsLayer
        self.resolutionWidth = resolutionWidth
        self.resolutionHeight = resolutionHeight
        self.frameDropsEnabled = frameDropsEnabled
        self.metalFXEnabled = metalFXEnabled
    }

    /// Computed resolution size.
    public var resolution: CGSize {
        return CGSize(width: resolutionWidth, height: resolutionHeight)
    }
}

/// Graphics layer enum (D3DMetal, DXVK, etc.).
public enum GraphicsLayer: String, Codable, Sendable, CaseIterable {
    case auto
    case d3dmetal
    case dxvk
    case native

    public var displayName: String {
        switch self {
        case .auto: return "Auto"
        case .d3dmetal: return "D3DMetal"
        case .dxvk: return "DXVK"
        case .native: return "Native"
        }
    }
}

/// Wine-related bottle settings.
public struct WineSettings: Codable, Sendable, Hashable {
    public var syncMode: SyncMode
    public var audioBackend: String

    public init(
        syncMode: SyncMode = .native,
        audioBackend: String = "coreaudio"
    ) {
        self.syncMode = syncMode
        self.audioBackend = audioBackend
    }
}

/// Sync mode for Wine prefix.
public enum SyncMode: String, Codable, Sendable, CaseIterable {
    case native
    case posix
    case fcntl

    public var displayName: String {
        switch self {
        case .native: return "Native"
        case .posix: return "POSIX"
        case .fcntl: return "fcntl"
        }
    }
}

/// Performance-related bottle settings.
public struct PerformanceSettings: Codable, Sendable, Hashable {
    public var cpuCount: Int
    public var memoryMB: Int

    public init(
        cpuCount: Int = 0, // 0 = auto
        memoryMB: Int = 0 // 0 = auto
    ) {
        self.cpuCount = cpuCount
        self.memoryMB = memoryMB
    }
}
