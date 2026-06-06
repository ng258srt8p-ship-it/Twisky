import Foundation

public struct SteamGame: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let developer: String
    public let apiType: APIType
    public let sizeGB: Double
    public let installed: Bool
    public let installPath: String

    public init(
        id: String,
        name: String,
        developer: String,
        apiType: APIType,
        sizeGB: Double,
        installed: Bool,
        installPath: String = ""
    ) {
        self.id = id
        self.name = name
        self.developer = developer
        self.apiType = apiType
        self.sizeGB = sizeGB
        self.installed = installed
        self.installPath = installPath
    }

    public var formattedSize: String {
        if sizeGB >= 100 {
            String(format: "%.0f GB", sizeGB)
        } else {
            String(format: "%.1f GB", sizeGB)
        }
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    public static func == (lhs: SteamGame, rhs: SteamGame) -> Bool {
        lhs.id == rhs.id
    }
}

public enum APIType: String, CaseIterable, Codable, Sendable {
    case dx9 = "DX9"
    case dx10 = "DX10"
    case dx11 = "DX11"
    case dx12 = "DX12"
    case vulkan = "Vulkan"

    public var colorIdentifier: String {
        switch self {
        case .dx9: "orange"
        case .dx10: "teal"
        case .dx11: "blue"
        case .dx12: "purple"
        case .vulkan: "red"
        }
    }
}
