import Foundation

public extension FileManager {
    var twiskySupportDirectory: URL {
        urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: "/tmp")
            .appendingPathComponent("Twisky")
    }

    var bottlesDirectory: URL {
        twiskySupportDirectory.appendingPathComponent("Bottles")
    }

    var logsDirectory: URL {
        twiskySupportDirectory.appendingPathComponent("Logs")
    }

    func ensureTwiskyDirectories() {
        try? createDirectory(at: bottlesDirectory, withIntermediateDirectories: true)
        try? createDirectory(at: logsDirectory, withIntermediateDirectories: true)
    }
}
