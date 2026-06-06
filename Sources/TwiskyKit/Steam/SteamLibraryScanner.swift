import Foundation

public final class SteamLibraryScanner: @unchecked Sendable {
    public static let shared = SteamLibraryScanner()

    public func scanGames(bottle: Bottle) -> [SteamGame] {
        twiskyLogger.info("Scanning Steam games for bottle \(bottle.name)")
        guard SteamHelper.isSteamInstalled(bottle: bottle) else {
            twiskyLogger.warning("Steam not installed in bottle \(bottle.name)")
            return []
        }

        let prefix = bottle.winePrefixPath.path
        let steamAppsPath = "\(prefix)/drive_c/Program Files (x86)/Steam/steamapps"

        var allGames: [SteamGame] = []
        var scannedIDs = Set<String>()

        let libraryPaths = libraryFolders(from: "\(steamAppsPath)/libraryfolders.vdf")
        twiskyLogger.debug("Found \(libraryPaths.count) library folder paths to scan")

        let pathsToScan = [steamAppsPath] + libraryPaths

        for libPath in pathsToScan {
            let manifestsPath: String
            if libPath.hasPrefix("/") {
                manifestsPath = "\(libPath)/steamapps"
            } else {
                manifestsPath = libPath
            }
            let games = scanManifests(in: manifestsPath)
            twiskyLogger.debug("Found \(games.count) games in \(libPath)")
            for game in games {
                if !scannedIDs.contains(game.id) {
                    scannedIDs.insert(game.id)
                    allGames.append(game)
                }
            }
        }

        twiskyLogger.info("Found \(allGames.count) total Steam games in bottle \(bottle.name)")
        return allGames.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func libraryFolders(from path: String) -> [String] {
        guard let data = try? String(contentsOfFile: path, encoding: .utf8),
              let parsed = VDFParser.parse(data),
              let libraries = parsed["libraryfolders"]
        else { return [] }

        var folders: [String] = []
        if case .object(let libs) = libraries {
            for (_, value) in libs {
                if case .object(let folder) = value,
                   case .string(let pathVal) = folder["path"] {
                    folders.append(normalizePath(pathVal))
                }
            }
        }
        return folders
    }

    private func normalizePath(_ path: String) -> String {
        let unix = path.replacingOccurrences(of: "\\", with: "/")
        if let colonRange = unix.range(of: ":/") {
            return String(unix[colonRange.upperBound...])
        }
        return unix
    }

    private func scanManifests(in path: String) -> [SteamGame] {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: path) else { return [] }

        var games: [SteamGame] = []
        for file in files where file.hasPrefix("appmanifest_") && file.hasSuffix(".acf") {
            let manifestPath = "\(path)/\(file)"
            guard let data = try? String(contentsOfFile: manifestPath, encoding: .utf8),
                  let manifest = VDFParser.parseManifest(data),
                  let appID = manifest["AppState.appid"],
                  let name = manifest["AppState.name"]
            else { continue }

            let installDir = manifest["AppState.installdir"] ?? name
            let sizeOnDisk = manifest["AppState.SizeOnDisk"].flatMap { Double($0) } ?? 0
            let sizeGB = sizeOnDisk / 1_000_000_000

            let gamePath = "\(path)/common/\(installDir)"
            let apiType = detectAPIType(gamePath: gamePath)
            let installed = fm.fileExists(atPath: gamePath)

            let game = SteamGame(
                id: appID,
                name: name,
                developer: "",
                apiType: apiType,
                sizeGB: max(sizeGB, 0.1),
                installed: installed,
                installPath: gamePath
            )
            games.append(game)
        }
        return games
    }

    private func detectAPIType(gamePath: String) -> APIType {
        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(atPath: gamePath) else { return .dx11 }

        let files = Set(contents.map { $0.lowercased() })

        if files.contains("d3d12.dll") || files.contains("dxgi.dll") || files.contains("d3d12core.dll") {
            return .dx12
        }
        if files.contains("d3d11.dll") || files.contains("d3d10.dll") || files.contains("d3d10_1.dll") {
            return .dx11
        }
        if files.contains("d3d9.dll") || files.contains("d3d8.dll") {
            return .dx9
        }
        if files.contains("vulkan-1.dll") || files.contains("vulkan.dll") {
            return .vulkan
        }

        return .dx11
    }
}
