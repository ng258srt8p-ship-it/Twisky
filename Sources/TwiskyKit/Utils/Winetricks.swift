import Foundation

public final class Winetricks: Sendable {
    public static let components: [WinetricksComponent] = [
        WinetricksComponent(name: "DirectX 9", verb: "dxvk", category: .runtimes),
        WinetricksComponent(name: "DirectX 11", verb: "dxvk", category: .runtimes),
        WinetricksComponent(name: ".NET Framework 4.8", verb: "dotnet48", category: .runtimes),
        WinetricksComponent(name: "Visual C++ 2015-2022", verb: "vcrun2022", category: .runtimes),
        WinetricksComponent(name: "Visual C++ 2013", verb: "vcrun2013", category: .runtimes),
        WinetricksComponent(name: "DirectPlay", verb: "directplay", category: .games),
        WinetricksComponent(name: "PhysX", verb: "physx", category: .games),
        WinetricksComponent(name: "XACT", verb: "xact", category: .games),
        WinetricksComponent(name: "XInput", verb: "xinput", category: .games),
        WinetricksComponent(name: "Core Fonts", verb: "corefonts", category: .fonts),
        WinetricksComponent(name: "Tahoma Font", verb: "tahoma", category: .fonts),
    ]

    public static func install(verb: String, prefix: String) async throws {
        guard let wine = WhiskyWineInstaller.wineURL else {
            throw WinetricksError.wineNotFound
        }
        let process = Process()
        process.executableURL = wine
        process.arguments = ["winetricks", "-q", verb]
        var env = ProcessInfo.processInfo.environment
        env["WINEPREFIX"] = prefix
        process.environment = env
        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            throw WinetricksError.installFailed("winetricks exited with code \(process.terminationStatus)")
        }
    }

    public enum WinetricksError: Error, LocalizedError {
        case wineNotFound
        case installFailed(String)

        public var errorDescription: String? {
            switch self {
            case .wineNotFound: "Wine not found"
            case .installFailed(let msg): "Winetricks installation failed: \(msg)"
            }
        }
    }
}

public struct WinetricksComponent: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let verb: String
    public let category: WinetricksCategory

    public init(id: String = UUID().uuidString, name: String, verb: String, category: WinetricksCategory) {
        self.id = id
        self.name = name
        self.verb = verb
        self.category = category
    }

    public static func == (lhs: WinetricksComponent, rhs: WinetricksComponent) -> Bool {
        lhs.verb == rhs.verb
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(verb)
    }
}

public extension WinetricksComponent {
    enum WinetricksCategory: String, CaseIterable, Identifiable, Sendable {
        case runtimes = "Runtimes"
        case games = "Game Components"
        case fonts = "Fonts"

        public var id: String { rawValue }
    }
}
