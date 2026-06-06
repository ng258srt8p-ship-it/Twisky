import Foundation

public final class WhiskyWineInstaller {
    static let knownPaths = [
        "/opt/homebrew/bin/wine",
        "/usr/local/bin/wine",
        "/Library/GamePortingToolkit/Wine/usr/local/bin/wine",
    ]

    public static var wineURL: URL? {
        if let path = findWinePath() {
            twiskyLogger.info("Wine found at: \(path)")
            return URL(fileURLWithPath: path)
        }
        twiskyLogger.warning("wineURL: no Wine binary found")
        return nil
    }

    private static func findWinePath() -> String? {
        twiskyLogger.info("Starting Wine binary search")

        for path in knownPaths {
            let exists = FileManager.default.fileExists(atPath: path)
            twiskyLogger.info("Checking known path: \(path) -> \(exists ? "FOUND" : "not found")")
            if exists { return path }
        }

        let homebrewPrefix = ProcessInfo.processInfo.environment["HOMEBREW_PREFIX"] ?? "/opt/homebrew"
        twiskyLogger.info("Homebrew prefix: \(homebrewPrefix) (from env: \(ProcessInfo.processInfo.environment["HOMEBREW_PREFIX"] ?? "nil"))")

        for cellarRoot in [homebrewPrefix + "/Cellar", homebrewPrefix + "/Caskroom"] {
            let cellarExists = FileManager.default.fileExists(atPath: cellarRoot)
            twiskyLogger.info("Checking cellar root: \(cellarRoot) -> \(cellarExists ? "exists" : "not found")")
            if FileManager.default.fileExists(atPath: cellarRoot) {
                if let topEntries = try? FileManager.default.contentsOfDirectory(atPath: cellarRoot) {
                    twiskyLogger.info("Contents of \(cellarRoot): \(topEntries)")
                    for top in topEntries where top.hasPrefix("wine") {
                        let wineDir = "\(cellarRoot)/\(top)"
                        twiskyLogger.info("Found wine directory: \(wineDir)")
                        if let versions = try? FileManager.default.contentsOfDirectory(atPath: wineDir) {
                            twiskyLogger.info("Versions in \(wineDir): \(versions)")
                            for ver in versions where !ver.hasPrefix(".") {
                                let binPath = "\(wineDir)/\(ver)/bin/wine"
                                let binExists = FileManager.default.fileExists(atPath: binPath)
                                twiskyLogger.info("Checking binary: \(binPath) -> \(binExists ? "FOUND" : "not found")")
                                if binExists { return binPath }
                            }
                        } else {
                            twiskyLogger.warning("Could not read contents of wine directory: \(wineDir)")
                        }
                    }
                } else {
                    twiskyLogger.warning("Could not read cellar root contents: \(cellarRoot)")
                }
            }
        }

        let appBundlePaths = [
            "/Applications/Wine.app/Contents/MacOS/wine",
            "/Applications/Wine-Stable.app/Contents/MacOS/wine",
            "/Applications/Lemon_Wine.app/Contents/Resources/wine/bin/wine",
        ]
        for p in appBundlePaths {
            let exists = FileManager.default.fileExists(atPath: p)
            twiskyLogger.info("Checking app bundle path: \(p) -> \(exists ? "FOUND" : "not found")")
            if exists { return p }
        }

        twiskyLogger.warning("Wine binary not found after checking all paths")
        return nil
    }

    public enum WineError: Error, LocalizedError {
        case wineNotInstalled
        case prefixInitFailed(String)
        case homebrewNotInstalled
        case installFailed(String)

        public var errorDescription: String? {
            switch self {
            case .wineNotInstalled: "Wine is not installed"
            case .prefixInitFailed(let msg): "Prefix initialization failed: \(msg)"
            case .homebrewNotInstalled: "Homebrew is not installed"
            case .installFailed(let msg): "Wine installation failed: \(msg)"
            }
        }
    }

    public enum WineVerifyStatus: String, Sendable {
        case verifying
        case ready
        case failed
        case notInstalled
    }

    public struct WineVersion: Identifiable, Sendable {
        public let id: UUID = UUID()
        public let version: String
        public let path: String

        public static func unknown(path: String) -> WineVersion {
            WineVersion(version: "Unknown", path: path)
        }
    }

    public struct WineVerification: Sendable {
        public let status: WineVerifyStatus
        public let version: WineVersion?
        public let message: String

        public static var verifying: WineVerification {
            WineVerification(status: .verifying, version: nil, message: "Verifying Wine...")
        }

        public static func ready(version: String?, path: String?) -> WineVerification {
            let ver = version.map { WineVersion(version: $0, path: path ?? "") }
                ?? (path.map { WineVersion.unknown(path: $0) })
            return WineVerification(status: .ready, version: ver, message: "Wine is ready")
        }

    public static func failed(reason: String) -> WineVerification {
        WineVerification(status: .failed, version: nil, message: reason)
    }
}

    public struct WineDiagnostics: Sendable {
        public let winePath: String?
        public let pathExists: Bool
        public let isExecutable: Bool
        public let exitCode: Int32?
        public let stdout: String
        public let stderr: String
        public let status: WineVerifyStatus
        public let version: String?
        public let errorMessage: String

        public var summary: String {
            var parts: [String] = []
            parts.append("Wine Path: \(winePath ?? "not found")")
            parts.append("Path Exists: \(pathExists)")
            parts.append("Is Executable: \(isExecutable)")
            if let exitCode {
                parts.append("Exit Code: \(exitCode)")
            }
            if let version {
                parts.append("Version: \(version)")
            }
            if !stderr.isEmpty {
                parts.append("Stderr: \(stderr)")
            }
            if !errorMessage.isEmpty {
                parts.append("Error: \(errorMessage)")
            }
            return parts.joined(separator: "\n")
        }

        public static var notFound: WineDiagnostics {
            WineDiagnostics(
                winePath: nil,
                pathExists: false,
                isExecutable: false,
                exitCode: nil,
                stdout: "",
                stderr: "",
                status: .notInstalled,
                version: nil,
                errorMessage: "Wine executable not found"
            )
        }

        public static func failed(status: WineVerifyStatus, winePath: String?, exitCode: Int32?, stdout: String, stderr: String, errorMessage: String) -> WineDiagnostics {
            WineDiagnostics(
                winePath: winePath,
                pathExists: winePath.map { FileManager.default.fileExists(atPath: $0) } ?? false,
                isExecutable: winePath.map { FileManager.default.isExecutableFile(atPath: $0) } ?? false,
                exitCode: exitCode,
                stdout: stdout,
                stderr: stderr,
                status: status,
                version: nil,
                errorMessage: errorMessage
            )
        }

        public static func ready(winePath: String, version: String) -> WineDiagnostics {
            WineDiagnostics(
                winePath: winePath,
                pathExists: true,
                isExecutable: true,
                exitCode: 0,
                stdout: version,
                stderr: "",
                status: .ready,
                version: version,
                errorMessage: ""
            )
        }
    }

    public static func diagnoseWine() -> WineDiagnostics {
        let winePath = wineURL?.path
        twiskyLogger.info("diagnoseWine: wineURL = \(winePath ?? "nil")")

        guard let path = winePath else {
            twiskyLogger.warning("diagnoseWine: wineURL returned nil")
            let diagnostics = WineDiagnostics.notFound
            twiskyLogger.info("diagnoseWine result: \(diagnostics.summary)")
            return diagnostics
        }

        let pathExists = FileManager.default.fileExists(atPath: path)
        let isExecutable = FileManager.default.isExecutableFile(atPath: path)
        twiskyLogger.info("diagnoseWine: pathExists=\(pathExists), isExecutable=\(isExecutable)")

        guard pathExists else {
            twiskyLogger.error("diagnoseWine: binary not found at \(path)")
            let diagnostics = WineDiagnostics.failed(
                status: .notInstalled,
                winePath: path,
                exitCode: nil,
                stdout: "",
                stderr: "",
                errorMessage: "Wine binary not found at \(path)"
            )
            twiskyLogger.info("diagnoseWine result: \(diagnostics.summary)")
            return diagnostics
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = ["--version"]
        process.environment = ProcessInfo.processInfo.environment

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        do {
            try process.run()
            process.waitUntilExit()

            let stdoutData = stdout.fileHandleForReading.readDataToEndOfFile()
            let stdoutStr = String(data: stdoutData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let stderrData = stderr.fileHandleForReading.readDataToEndOfFile()
            let stderrStr = String(data: stderrData, encoding: .utf8) ?? ""

            twiskyLogger.info("diagnoseWine: exitCode=\(process.terminationStatus), stdout='\(stdoutStr)', stderr='\(stderrStr)'")

            if process.terminationStatus == 0 && !stdoutStr.isEmpty {
                let diagnostics = WineDiagnostics.ready(winePath: path, version: stdoutStr)
                twiskyLogger.info("diagnoseWine result: \(diagnostics.summary)")
                return diagnostics
            }

            let diagnostics = WineDiagnostics.failed(
                status: process.terminationStatus == 0 ? .failed : .notInstalled,
                winePath: path,
                exitCode: process.terminationStatus,
                stdout: stdoutStr,
                stderr: stderrStr,
                errorMessage: stdoutStr.isEmpty ? "Wine --version produced no output" : "Wine exited with code \(process.terminationStatus)"
            )
            twiskyLogger.info("diagnoseWine result: \(diagnostics.summary)")
            return diagnostics
        } catch {
            let diagnostics = WineDiagnostics.failed(
                status: .failed,
                winePath: path,
                exitCode: nil,
                stdout: "",
                stderr: "",
                errorMessage: "Failed to start Wine: \(error.localizedDescription)"
            )
            twiskyLogger.info("diagnoseWine result: \(diagnostics.summary)")
            return diagnostics
        }
    }

    public static func verifyWineInstalled() -> WineVerification {
        let diagnostics = diagnoseWine()
        switch diagnostics.status {
        case .ready:
            return WineVerification.ready(version: diagnostics.version, path: diagnostics.winePath)
        case .notInstalled:
            return WineVerification.failed(reason: diagnostics.errorMessage)
        case .failed:
            return WineVerification.failed(reason: diagnostics.errorMessage)
        case .verifying:
            return WineVerification.verifying
        }
    }

    public static var wineVersion: WineVerification? {
        guard let path = wineURL?.path else {
            return WineVerification(status: .notInstalled, version: nil, message: "Wine executable not found")
        }
        return WineVerification(status: .ready, version: WineVersion(version: "Detected", path: path), message: "Wine detected at \(path)")
    }

    @MainActor
    public static func verifyBottleReady(for bottle: Bottle) async -> WineVerification {
        guard let winePath = wineURL?.path, FileManager.default.fileExists(atPath: winePath) else {
            twiskyLogger.error("Wine binary not found for bottle \(bottle.name)")
            return WineVerification.failed(reason: "Wine executable not installed")
        }

        do {
            try await initializePrefix(prefix: bottle.winePrefixPath.path)
        } catch {
            twiskyLogger.warning("Failed to initialize prefix for \(bottle.name), proceeding with verification")
        }

        let structureOK = await WhiskyWineInstaller.verifyBottleStructure(path: bottle.winePrefixPath.path)
        if !structureOK {
            return WineVerification.failed(reason: "Bottle directory not ready")
        }

        twiskyLogger.info("Bottle \(bottle.name) is ready")
        return WineVerification.ready(version: nil, path: bottle.winePrefixPath.absoluteString)
    }

    @MainActor
    public static func isWhiskyWineInstalled() -> Bool {
        guard let winePath = wineURL?.path, FileManager.default.fileExists(atPath: winePath) else {
            twiskyLogger.debug("isWhiskyWineInstalled: Wine not found")
            return false
        }
        twiskyLogger.debug("isWhiskyWineInstalled: Wine found at \(winePath)")
        return true
    }

    @MainActor
    public static func isBottleReady(_ bottle: Bottle) async -> Bool {
        let verification = await fullVerifyWine(bottle: bottle, winePath: nil)
        return verification.status == .ready
    }

    @MainActor
    public static func fullVerifyWine(bottle: Bottle?, winePath: String?) async -> WineVerification {
        guard let wineBinaryPath = winePath ?? wineURL?.path else {
            return WineVerification.failed(reason: "Wine executable not found on system")
        }

        do {
            let versionOutput = try await runWineVersion(path: wineBinaryPath, bottle: bottle)
            return WineVerification.ready(version: versionOutput, path: wineBinaryPath)
        } catch {
            twiskyLogger.error("Failed to verify Wine version: \(error.localizedDescription)")
            return WineVerification.failed(reason: error.localizedDescription)
        }
    }

    @MainActor
    public static func runWine(command: String, prefix: String?) throws {
        guard let wine = wineURL else { throw WineError.wineNotInstalled }

        let process = Process()
        process.executableURL = wine
        process.arguments = [command]
        if let prefix {
            var env = ProcessInfo.processInfo.environment
            env["WINEPREFIX"] = prefix
            process.environment = env
        }

        do { try process.run() }
        catch { throw WineError.wineNotInstalled }
    }

    @MainActor
    private static func runWineVersion(path winePath: String, bottle: Bottle?) async throws -> String {
        let wineUrl = URL(fileURLWithPath: winePath)
        var env = ProcessInfo.processInfo.environment
        if let bottle = bottle {
            env["WINEPREFIX"] = bottle.winePrefixPath.path
            env["WINEDLLOVERRIDES"] = "winemenubuilder,mscoree,dotnet40="
        }

        let process = Process()
        process.executableURL = wineUrl
        process.arguments = ["--version"]
        process.environment = env

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            twiskyLogger.error("Failed to start wine process: \(error.localizedDescription)")
            throw WineError.installFailed("Cannot start wine: \(error.localizedDescription)")
        }

        if process.terminationStatus != 0 {
            let stderrData = stderr.fileHandleForReading.readDataToEndOfFile()
            let msg = String(data: stderrData, encoding: .utf8) ?? "Process exited with code \(process.terminationStatus)"
            twiskyLogger.error("Wine returned error status \(process.terminationStatus): \(msg)")
            throw WineError.installFailed(msg)
        }

        let data = stdout.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if output.isEmpty {
            throw WineError.installFailed("Wine --version produced no output")
        }

        twiskyLogger.info("Verified Wine version: \(output)")
        return output
    }

    @MainActor
    public static func verifyBottleStructure(path: String) async -> Bool {
        let fm = FileManager.default
        let prefixURL = URL(fileURLWithPath: path)
        let driveCPath = prefixURL.appendingPathComponent("drive_c")
        let windowsDirPath = driveCPath.appendingPathComponent("windows").path
        let system32DirPath = driveCPath.appendingPathComponent("windows/System32").path

        guard fm.fileExists(atPath: path) else {
            twiskyLogger.debug("Bottle prefix directory missing: \(path)")
            return false
        }

        if fm.fileExists(atPath: driveCPath.path) {
            if (fm.fileExists(atPath: windowsDirPath) || fm.fileExists(atPath: system32DirPath)) {
                twiskyLogger.debug("Bottle structure complete: \(path)")
                return true
            }
            twiskyLogger.info("Bottle has partial structure (drive_c present): \(path)")
            return true
        }

        twiskyLogger.debug("No drive_c found in prefix: \(path)")
        return false
    }

    @MainActor
    public static func mainExecutableExists(_ bottle: Bottle) async -> Bool {
        let prefixPath = bottle.winePrefixPath.path
        let exeExists = await WhiskyWineInstaller.verifyBottleStructure(path: prefixPath)
        twiskyLogger.info("Bottle \(bottle.name) executable check completed: \(exeExists ? "ready" : "incomplete")")
        return exeExists
    }

    public static func initializePrefix(prefix: String) async throws {
        guard let wine = wineURL else { throw WineError.wineNotInstalled }

        var env = ProcessInfo.processInfo.environment
        env["WINEPREFIX"] = prefix
        env["WINEMSYNC"] = "1"
        env["WINEESYNC"] = "1"
        env["WINEDLLOVERRIDES"] = "winemenubuilder,mscoree,dotnet40="

        let process = Process()
        process.executableURL = wine
        process.arguments = ["wineboot", "-i"]
        process.environment = env

        twiskyLogger.info("Initializing Wine prefix: \(prefix)")

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        do { try process.run() } catch { throw WineError.prefixInitFailed("Cannot start wineboot") }

        return try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { proc in
                if proc.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let data = stderr.fileHandleForReading.readDataToEndOfFile()
                    let msg = String(data: data, encoding: .utf8) ?? "Unknown error"
                    continuation.resume(throwing: WineError.prefixInitFailed(msg))
                }
            }
        }
    }

    public static func verifyWineAndCheckPrefix(winePath wineBinaryPath: String, prefixPath: String) -> WineVerification {
        let fm = FileManager.default

        do {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: wineBinaryPath)
            process.arguments = ["--version"]
            process.environment = ProcessInfo.processInfo.environment

            let stdout = Pipe()
            let stderr = Pipe()
            process.standardOutput = stdout
            process.standardError = stderr
            try process.run()
            process.waitUntilExit()

            guard process.terminationStatus == 0 else {
                let stderrData = stderr.fileHandleForReading.readDataToEndOfFile()
                let msg = String(data: stderrData, encoding: .utf8) ?? "Wine returned error"
                twiskyLogger.error("wine --version failed: \(msg)")
                return WineVerification.failed(reason: msg)
            }

            let data = stdout.fileHandleForReading.readDataToEndOfFile()
            let versionOutput = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !versionOutput.isEmpty else {
                return WineVerification.failed(reason: "wine --version produced no output")
            }

            twiskyLogger.info("Wine executable verified successfully: \(versionOutput)")

            let prefixDirExists = fm.fileExists(atPath: prefixPath)
            if !prefixDirExists {
                twiskyLogger.warning("Wine binary exists but Wine prefix directory missing: \(prefixPath)")
                return WineVerification.failed(reason: "Wine prefix not initialized")
            }

            let driveCPath = URL(fileURLWithPath: prefixPath).appendingPathComponent("drive_c").path
            let hasDriveC = fm.fileExists(atPath: driveCPath)

            let registryDLLPath = "\(prefixPath)/drive_c/windows/system32/ntdll.dll"
            let hasRegistry = fm.fileExists(atPath: registryDLLPath)

            if hasDriveC && hasRegistry {
                twiskyLogger.info("Wine prefix fully verified: wine \(versionOutput), drive_c present, registry DLL found")
                return WineVerification.ready(
                    version: versionOutput,
                    path: wineBinaryPath + " | prefix: \(prefixPath)"
                )
            }

            var issues: [String] = []
            if !hasDriveC { issues.append("drive_c missing") }
            if !hasRegistry { issues.append("registry DLL (ntdll.dll) not found") }
            let issueMsg = "Wine prefix partially configured: \(issues.joined(separator: ", "))"
            twiskyLogger.warning(issueMsg)
            return WineVerification.failed(reason: issueMsg)
        } catch {
            let msg = "Failed to run Wine executable: \(error.localizedDescription)"
            twiskyLogger.error(msg)
            return WineVerification.failed(reason: msg)
        }
    }

    public static func isHomebrewInstalled() -> Bool {
        FileManager.default.fileExists(atPath: "/opt/homebrew/bin/brew")
            || FileManager.default.fileExists(atPath: "/usr/local/bin/brew")
    }

    public static func installWineViaHomebrew(
        progress: @escaping @Sendable (ProgressUpdate) -> Void
    ) async throws {
        guard isHomebrewInstalled() else { throw WineError.homebrewNotInstalled }

        let brewPath = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]
            .first(where: { FileManager.default.fileExists(atPath: $0) })!

        let candidateCasks = ["wine-stable", "wine@devel", "wine@staging"]
        var selectedCask = candidateCasks[0]

        for cask in candidateCasks {
            let infoProc = Process()
            infoProc.executableURL = URL(fileURLWithPath: brewPath)
            infoProc.arguments = ["info", "--cask", cask]
            let outPipe = Pipe()
            infoProc.standardOutput = outPipe
            do {
                try infoProc.run()
                infoProc.waitUntilExit()
                if infoProc.terminationStatus == 0 {
                    let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                    let infoOutput = String(data: data, encoding: .utf8) ?? ""
                    if !infoOutput.contains("Not installed") && !infoOutput.contains("No available formula") {
                        selectedCask = cask
                        break
                    }
                }
            } catch {
                continue
            }
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: brewPath)
        process.arguments = ["install", "--cask", selectedCask, "--force"]
        var brewEnv = ProcessInfo.processInfo.environment
        brewEnv["HOMEBREW_NO_AUTO_UPDATE"] = "1"
        brewEnv["HOMEBREW_NO_INSTALL_CLEANUP"] = "1"
        brewEnv["HOMEBREW_NO_ANALYTICS"] = "1"
        brewEnv["HOMEBREW_NO_ENV_HINTS"] = "1"
        process.environment = brewEnv

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        progress(ProgressUpdate(phase: .preparing, progress: 0.05, message: "Starting Homebrew installation of \(selectedCask)..."))

        let state = InstallState()
        return try await withCheckedThrowingContinuation { continuation in
            stdout.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                guard !data.isEmpty, let line = String(data: data, encoding: .utf8) else { return }
                let (phase, prog, msg) = WhiskyWineInstaller.classifyOutputLine(line, previousPhase: state.currentPhase)
                state.update(phase: phase, message: msg)
                if let m = msg, !m.isEmpty {
                    DispatchQueue.main.async {
                        progress(ProgressUpdate(phase: phase, progress: prog, message: m))
                    }
                }
            }

            stderr.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                guard !data.isEmpty, let line = String(data: data, encoding: .utf8) else { return }
                let (phase, prog, msg) = WhiskyWineInstaller.classifyOutputLine(line, previousPhase: state.currentPhase)
                state.update(phase: phase, message: msg)
                if let m = msg, !m.isEmpty {
                    DispatchQueue.main.async {
                        progress(ProgressUpdate(phase: phase, progress: prog, message: m))
                    }
                }
            }

            process.terminationHandler = { proc in
                stdout.fileHandleForReading.readabilityHandler = nil
                stderr.fileHandleForReading.readabilityHandler = nil

                if proc.terminationStatus == 0 {
                    DispatchQueue.main.async {
                        progress(ProgressUpdate(phase: .done, progress: 1.0, message: "Wine installed successfully"))
                    }
                    continuation.resume()
                } else {
                    let lastMsg = state.lastMessage ?? "Unknown error"
                    continuation.resume(throwing: WineError.installFailed(lastMsg))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: WineError.installFailed(error.localizedDescription))
            }
        }
    }

    private final class InstallState: @unchecked Sendable {
        private let lock = NSLock()
        private(set) var currentPhase: InstallPhase = .preparing
        private(set) var lastMessage: String?

        func update(phase: InstallPhase, message: String?) {
            lock.withLock {
                currentPhase = phase
                if let message { lastMessage = message }
            }
        }
    }

    private static func classifyOutputLine(
        _ line: String,
        previousPhase: InstallPhase
    ) -> (InstallPhase, Double, String?) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.hasPrefix("==> Downloading") {
            let msg = trimmed.replacingOccurrences(of: "==> ", with: "")
            return (.downloading, 0.2, msg)
        }
        if trimmed.hasPrefix("==> Fetching") {
            let msg = trimmed.replacingOccurrences(of: "==> ", with: "")
            return (.fetching, 0.1, msg)
        }
        if trimmed.hasPrefix("==> Installing dependencies") || trimmed.hasPrefix("==> Installing") || trimmed.hasPrefix("==> Moving") {
            let msg = trimmed.replacingOccurrences(of: "==> ", with: "")
            return (.installing, 0.5, msg)
        }
        if trimmed.hasPrefix("==> Pouring") || trimmed.hasPrefix("==> Linking") {
            let msg = trimmed.replacingOccurrences(of: "==> ", with: "")
            return (.pouring, 0.7, msg)
        }
        if (trimmed.first == "\u{1F37A}") || trimmed.contains("Summary") {
            return (.done, 0.95, "Finalizing installation...")
        }
        if trimmed.contains("Error:") {
            return (previousPhase, -1, trimmed)
        }

        if !trimmed.isEmpty && !trimmed.hasPrefix("#") {
            return (previousPhase, previousPhase.defaultProgress, trimmed)
        }

        return (previousPhase, previousPhase.defaultProgress, nil)
    }

    public enum InstallPhase: String, Sendable {
        case preparing = "Preparing"
        case fetching = "Fetching dependencies"
        case downloading = "Downloading"
        case installing = "Installing"
        case pouring = "Pouring bottle"
        case done = "Done"

        var defaultProgress: Double {
            switch self {
            case .preparing: 0.0
            case .fetching: 0.1
            case .downloading: 0.3
            case .installing: 0.5
            case .pouring: 0.75
            case .done: 1.0
            }
        }
    }

    public struct ProgressUpdate: Sendable {
        public let phase: InstallPhase
        public let progress: Double
        public let message: String
    }
}

public final class WhiskyWineInstaller2 {
    public static func runProgram(_ program: Program, bottle: Bottle) throws {
        twiskyLogger.info("Launching program: \(program.name) in bottle \(bottle.name)")
        guard let wine = WhiskyWineInstaller.wineURL else { throw WhiskyWineInstaller.WineError.wineNotInstalled }
        let process = Process()
        process.executableURL = wine
        process.arguments = [program.path]

        var env = environment(for: bottle)
        if let programSettings = program.settings {
            for (key, value) in programSettings.envVars {
                env[key] = value
            }
            if !programSettings.launchArgs.isEmpty {
                process.arguments?.append(programSettings.launchArgs)
            }
        }
        process.environment = env

        do {
            try process.run()
            twiskyLogger.info("Program launched: \(program.name)")
        } catch {
            twiskyLogger.error("Failed to launch program \(program.name): \(error)")
            throw error
        }
    }

    public static func launchExecutable(path: String, bottle: Bottle) throws {
        twiskyLogger.info("Launching executable: \(path) in bottle \(bottle.name)")
        guard let wine = WhiskyWineInstaller.wineURL else { throw WhiskyWineInstaller.WineError.wineNotInstalled }
        let process = Process()
        process.executableURL = wine
        process.arguments = [path]
        process.environment = environment(for: bottle)

        do {
            try process.run()
            twiskyLogger.info("Executable launched: \(path)")
        } catch {
            twiskyLogger.error("Failed to launch executable \(path): \(error)")
            throw error
        }
    }

    public static func launchSteam(bottle: Bottle) throws {
        twiskyLogger.info("Launching Steam in bottle \(bottle.name)")
        guard let wine = WhiskyWineInstaller.wineURL else { throw WhiskyWineInstaller.WineError.wineNotInstalled }
        guard let steamExecutable = bottle.steamPath else {
            twiskyLogger.error("Steam executable not found in bottle \(bottle.name)")
            throw WhiskyWineInstaller.WineError.wineNotInstalled
        }

        let process = Process()
        process.executableURL = wine
        process.arguments = [steamExecutable.path]

        var env = environment(for: bottle)
        env["STEAM_DISABLE_NEW_WEBHELPER"] = "1"
        env["STEAM_FORCE_USE_NEW_ONION_FILE"] = "0"
        env["STEAM_DISABLE_OVERLAY"] = "1"
        env["__GLVND_DISALLOW_PATCHING"] = "1"
        process.environment = env

        do {
            try process.run()
            twiskyLogger.info("Steam launched in bottle \(bottle.name)")
        } catch {
            twiskyLogger.error("Failed to launch Steam: \(error)")
            throw error
        }
    }

    private static func environment(for bottle: Bottle) -> [String: String] {
        var env: [String: String] = [:]
        env["WINEPREFIX"] = bottle.winePrefixPath.path
        env["WINEMSYNC"] = bottle.settings.syncMode == .msync ? "1" : "0"
        env["WINEESYNC"] = bottle.settings.syncMode == .esync ? "1" : "0"
        env["MTL_HUD_ENABLED"] = bottle.settings.metalHud ? "1" : "0"
        if bottle.settings.metalFX {
            env["D3DM_ENABLE_METALFX"] = "1"
        }
        if bottle.settings.avx {
            env["ROSETTA_ADVERTISE_AVX"] = "1"
        }
        return env
    }
}

// Backward-compatible alias used by existing views
public typealias Wine = WhiskyWineInstaller2
