import Foundation

public struct D3DMetalConfig: Codable, Sendable {
    public var enabled: Bool
    public var metalFXUpscaling: Bool
    public var metalFXFrameGeneration: Bool
    public var hudEnabled: Bool

    public init(
        enabled: Bool = true,
        metalFXUpscaling: Bool = false,
        metalFXFrameGeneration: Bool = false,
        hudEnabled: Bool = false
    ) {
        self.enabled = enabled
        self.metalFXUpscaling = metalFXUpscaling
        self.metalFXFrameGeneration = metalFXFrameGeneration
        self.hudEnabled = hudEnabled
    }

    public var environmentVariables: [String: String] {
        var env: [String: String] = [:]
        guard enabled else { return env }

        if metalFXUpscaling {
            env["D3DM_ENABLE_METALFX"] = "1"
        }
        if metalFXFrameGeneration {
            env["D3DM_ENABLE_METALFX_FRAME_GENERATION"] = "1"
        }
        if hudEnabled {
            env["D3DM_HUD"] = "1"
        }
        return env
    }
}
