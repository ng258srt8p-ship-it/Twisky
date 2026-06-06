import Foundation

public struct DXMTConfig: Codable, Sendable {
    public var enabled: Bool
    public var hudEnabled: Bool
    public var asyncCompilation: Bool

    public init(
        enabled: Bool = true,
        hudEnabled: Bool = false,
        asyncCompilation: Bool = true
    ) {
        self.enabled = enabled
        self.hudEnabled = hudEnabled
        self.asyncCompilation = asyncCompilation
    }

    public var environmentVariables: [String: String] {
        var env: [String: String] = [:]
        guard enabled else { return env }

        if hudEnabled {
            env["DXMT_HUD"] = "1"
        }
        if asyncCompilation {
            env["DXMT_ASYNC"] = "1"
        }
        return env
    }
}
