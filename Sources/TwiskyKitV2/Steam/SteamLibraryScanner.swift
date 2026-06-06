import Foundation

/// Scans a Wine bottle for Steam libraries and game manifests.
/// Uses V1's multi-library scanning logic (iterates ALL library folders,
/// deduplicates by app ID) with V2's actor-based architecture.
public actor SteamLibraryScanner {
    private let processRunner: ProcessRunner

    public init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Check if Steam is installed in a bottle.
    public func isSteamInstalled(bottle: Bottle) -> Bool {
        let steamExe = bottle.prefixPath.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe")
        return FileManager.default.fileExists(atPath: steamExe.path)
    }

    /// Scan for Steam libraries in a bottle.
    /// Uses V1's multi-library scanning: reads ALL library folders from libraryfolders.vdf,
    /// scans manifests across all paths, and deduplicates by app ID.
    public func scanGames(bottle: Bottle) async throws -> [SteamGame] {
        guard isSteamInstalled(bottle: bottle) else {
            throw TwiskyError.steamNotInstalled(bottle: bottle.name)
        }

        // V1's approach: read from root libraryfolders.vdf (not config/)
        let steamAppsPath = bottle.prefixPath.appendingPathComponent(
            "drive_c/Program Files (x86)/Steam/steamapps"
        )
        let libraryfoldersPath = steamAppsPath.appendingPathComponent("libraryfolders.vdf")

        guard FileManager.default.fileExists(atPath: libraryfoldersPath.path) else {
            throw TwiskyError.steamScanFailed("libraryfolders.vdf not found at \(libraryfoldersPath.path)")
        }

        let data = try Data(contentsOf: libraryfoldersPath)
        let content = String(decoding: data, as: UTF8.self)

        var allGames: [SteamGame] = []
        var scannedIDs = Set<String>()

        // Discover all library folder paths from libraryfolders.vdf
        let libraryPaths = libraryFolders(from: content)
        let pathsToScan = [steamAppsPath.path] + libraryPaths

        for libPath in pathsToScan {
            let manifestsPath = libPath.hasSuffix("/steamapps") || libPath.hasSuffix("\\steamapps")
                ? libPath
                : libPath.appending("/steamapps")

            do {
                let games = try scanManifests(in: manifestsPath)
                for game in games {
                    // Deduplicate by app ID — V1's approach
                    if !scannedIDs.contains(game.id) {
                        scannedIDs.insert(game.id)
                        allGames.append(game)
                    }
                }
            } catch {
                // Skip unreadable library paths; continue scanning others
                continue
            }
        }

        return allGames.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Discover all Steam library folder paths from libraryfolders.vdf content.
    /// Returns normalized Unix-style paths.
    private func libraryFolders(from vdfContent: String) -> [String] {
        guard let parsed = VDFParser.parse(vdfContent),
              let libraries = parsed["libraryfolders"] else {
            return []
        }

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

    /// Normalize a Windows path to Unix-style.
    /// Strips drive letter prefix (e.g., "C:\foo\bar" → "/foo/bar").
    private func normalizePath(_ path: String) -> String {
        let unix = path.replacingOccurrences(of: "\\", with: "/")
        if let colonRange = unix.range(of: ":/") {
            return String(unix[colonRange.upperBound...])
        }
        return unix
    }

    /// Scan appmanifest_*.acf files in a steamapps directory.
    private func scanManifests(in path: String) throws -> [SteamGame] {
        let fm = FileManager.default
        guard let fileNames = try? fm.contentsOfDirectory(atPath: path) else {
            return []
        }

        var games: [SteamGame] = []
        for fileName in fileNames
            where fileName.hasPrefix("appmanifest_") && fileName.hasSuffix(".acf") {

            let manifestPath = "\(path)/\(fileName)"
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: manifestPath)),
                  let content = String(data: data, encoding: .utf8),
                  let manifest = VDFParser.parseFlat(content),
                  let appID = manifest["AppState.appid"],
                  let name = manifest["AppState.name"] else {
                continue
            }

            let installDir = manifest["AppState.installdir"] ?? name
            let lastPlayedUnix = manifest["AppState.lastplayed"]
            var lastPlayed: Date? = nil
            if let timestamp = lastPlayedUnix.flatMap({ Int64($0) }) {
                lastPlayed = Date(timeIntervalSince1970: TimeInterval(timestamp))
            }

            let playtimeMinutes = manifest["AppState.playtime_forever"].flatMap { Int($0) } ?? 0

            // Detect API type from DLL files in the game directory
            let gamePath = "\(path)/common/\(installDir)"
            let apiType = detectAPIType(in: URL(fileURLWithPath: gamePath))
            let installed = fm.fileExists(atPath: gamePath)

            let game = SteamGame(
                id: appID,
                name: name,
                installDir: installDir,
                installPath: installed ? gamePath : nil,
                lastPlayed: lastPlayed,
                playtimeForever: playtimeMinutes,
                hasShortcut: false,
                iconURL: nil,
                apiType: apiType
            )
            games.append(game)
        }
        return games
    }

    /// Detect API type from DLL files in a game directory.
    private func detectAPIType(in directory: URL) -> SteamGame.APIType? {
        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
            for fileURL in contents {
                let lowerName = fileURL.lastPathComponent.lowercased()
                switch lowerName {
                case "d3dmetal.dll":
                    return .d3dmetal
                case "dxvk.dll", "dxvk32.dll", "dxvk64.dll":
                    return .dxvk
                case "d3d9.dll", "d3d9x.dll":
                    return .d3d9
                case "vulkan-1.dll", "vulkan.dll":
                    return .vulkan
                case "opengl32.dll":
                    return .opengl
                default:
                    continue
                }
            }
        } catch {
            // Directory may not exist or be inaccessible
        }
        return nil
    }
}
