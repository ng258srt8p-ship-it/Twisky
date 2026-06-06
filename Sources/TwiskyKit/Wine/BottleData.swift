import Foundation
import os.log

public enum BottleDataError: Error, LocalizedError {
    case loadFailed
    case saveFailed(Error)

    public var errorDescription: String? {
        switch self {
        case .loadFailed: "Failed to load bottles"
        case .saveFailed(let error): "Failed to save bottles: \(error.localizedDescription)"
        }
    }
}

public final class BottleData {
    public static func loadBottles() -> [Bottle] {
        let url = bottlesFile
        twiskyLogger.info("Loading bottles from \(url.path)")
        guard let data = try? Data(contentsOf: url) else {
            twiskyLogger.info("No existing bottles file at \(url.path)")
            return []
         }
        do {
            let bottles = try JSONDecoder().decode([Bottle].self, from: data)
            twiskyLogger.info("Loaded \(bottles.count) bottle(s)")
            return bottles
          } catch {
            twiskyLogger.error("Failed to decode bottles from \(url.path): \(error)")
            return []
          }
       }

    public static func saveBottles(_ bottles: [Bottle]) {
        let url = bottlesFile
        twiskyLogger.debug("Saving \(bottles.count) bottle(s) to \(url.path)")
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
              )
            let data = try JSONEncoder().encode(bottles)
            try data.write(to: url, options: .atomic)
            twiskyLogger.debug("Bottles saved successfully")
            } catch {
            twiskyLogger.error("Failed to save bottles: \(error)")
           }
        }

    private static var bottlesFile: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first
        if let appSupport {
            return appSupport.appendingPathComponent("Twisky/bottles.json")
        }
        return URL(fileURLWithPath: "/tmp/Twisky/bottles.json")
    }
}

public final class SteamHelper {
    public static func isSteamInstalled(bottle: Bottle) -> Bool {
        guard let path = bottle.steamPath else {
            twiskyLogger.debug("Bottle \(bottle.name) has no steamPath")
            return false
        }
        let values = try? path.resourceValues(forKeys: [.isRegularFileKey])
        let installed = values?.isRegularFile == true
        twiskyLogger.debug("Steam installed for bottle \(bottle.name): \(installed)")
        return installed
    }

    public static func applySteamOptimization(to settings: inout BottleSettings) {
        twiskyLogger.info("Applying Steam compatibility settings")
        settings.windowsVersion = .win11
        settings.syncMode = .msync
        settings.graphicsLayer = .auto
    }
}
