import Foundation

public struct Bottle: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var settings: BottleSettings
    public var programs: [Program]
    public var dateCreated: Date
    public var dateModified: Date

    public init(
        id: UUID = UUID(),
        name: String,
        settings: BottleSettings = BottleSettings(),
        programs: [Program] = [],
        dateCreated: Date = Date(),
        dateModified: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.settings = settings
        self.programs = programs
        self.dateCreated = dateCreated
        self.dateModified = dateModified
    }

    public var winePrefixPath: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first
        let baseURL: URL
        if let appSupport {
            baseURL = appSupport.appendingPathComponent("Twisky")
        } else {
            baseURL = URL(fileURLWithPath: "/tmp").appendingPathComponent("Twisky")
        }
        return baseURL.appendingPathComponent("Bottles").appendingPathComponent(id.uuidString)
    }

    public var steamPath: URL? {
        winePrefixPath
             .appendingPathComponent("drive_c")
             .appendingPathComponent("Program Files (x86)")
             .appendingPathComponent("Steam")
             .appendingPathComponent("steam.exe")
      }

    public var registryDLLPath: String? {
         let path = winePrefixPath.appendingPathComponent("drive_c")
              .appendingPathComponent("windows/system32")
              .appendingPathComponent("ntdll.dll").path
         return FileManager.default.fileExists(atPath: path) ? path : nil
        }

    public var driveCProgramsPath: URL {
        winePrefixPath
             .appendingPathComponent("drive_c")
             .appendingPathComponent("Programs")
      }

      public init() {
         self.init(id: UUID(), name: "Untitled Bottle")
       }
}

public enum WinVersion: String, CaseIterable, Codable, Sendable {
    case win10 = "win10"
    case win11 = "win11"

    public var displayName: String {
        switch self {
        case .win10: "Windows 10"
        case .win11: "Windows 11"
        }
    }
}

public enum SyncMode: String, CaseIterable, Codable, Sendable {
    case none = "none"
    case esync = "esync"
    case msync = "msync"

    public var displayName: String {
        switch self {
        case .none: "None"
        case .esync: "ESYNC"
        case .msync: "MSYNC"
        }
    }
}

public enum GraphicsLayer: String, CaseIterable, Codable, Sendable {
    case auto = "auto"
    case d3dmetal = "d3dmetal"
    case dxmt = "dxmt"
    case dxvk = "dxvk"
    case wined3d = "wined3d"

    public var displayName: String {
        switch self {
        case .auto: "Auto (Recommended)"
        case .d3dmetal: "D3DMetal"
        case .dxmt: "DXMT"
        case .dxvk: "DXVK + MoltenVK"
        case .wined3d: "WineD3D (Fallback)"
        }
    }
}

public enum DXVKHUD: String, CaseIterable, Codable, Sendable {
    case off = "off"
    case fps = "fps"
    case full = "full"
}

public enum BottleTemplate: String, CaseIterable, Identifiable, Sendable {
    case standard = "Standard"
    case gaming = "Gaming"
    case steam = "Steam Gaming"

    public var id: Self { self }

    public var description: String {
        switch self {
        case .standard: "Standard Windows environment"
        case .gaming: "Pre-configured for gaming with optimal graphics"
        case .steam: "Steam-ready with compatibility optimizations"
        }
    }

    public var settings: BottleSettings {
        switch self {
        case .standard: BottleSettings()
        case .gaming:
            BottleSettings(
                windowsVersion: .win11,
                syncMode: .msync,
                graphicsLayer: .auto,
                metalFX: true
            )
        case .steam:
            BottleSettings(
                windowsVersion: .win11,
                syncMode: .msync,
                graphicsLayer: .auto,
                metalFX: true,
                avx: true
            )
        }
    }
}

public extension BottleTemplate {
    static let allCases: [BottleTemplate] = [.standard, .gaming, .steam]
}
