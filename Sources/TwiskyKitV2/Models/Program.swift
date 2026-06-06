import Foundation

/// Represents a Windows program (executable) within a bottle.
public struct Program: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public var name: String
    public var executablePath: String // Relative to bottle prefix
    public var arguments: String
    public var workingDirectory: String?
    public var icon: String?
    public var lastRun: Date?
    public var runCount: Int
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        executablePath: String,
        arguments: String = "",
        workingDirectory: String? = nil,
        icon: String? = nil,
        lastRun: Date? = nil,
        runCount: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.executablePath = executablePath
        self.arguments = arguments
        self.workingDirectory = workingDirectory
        self.icon = icon
        self.lastRun = lastRun
        self.runCount = runCount
        self.createdAt = createdAt
    }

    /// Full path to the executable within the bottle prefix.
    public var fullExecutablePath: String {
        if executablePath.hasPrefix("C:\\") {
            let winPath = executablePath
            var unixPath = winPath
            unixPath = unixPath.replacingOccurrences(of: "\\\\", with: "/", options: .regularExpression)
            unixPath = unixPath.replacingOccurrences(of: "C:", with: "", options: .literal)
            unixPath = "/" + unixPath
            return unixPath
        }
        return executablePath
    }

    /// Program type based on file extension.
    public var programType: ProgramType {
        let ext = (executablePath as NSString).pathExtension.lowercased()
        switch ext {
        case "exe": return .exe
        case "msi": return .msi
        case "bat", "cmd": return .batch
        case "lnk": return .shortcut
        default: return .unknown
        }
    }
}

public enum ProgramType: String, Codable, Sendable {
    case exe
    case msi
    case batch
    case shortcut
    case unknown
}
