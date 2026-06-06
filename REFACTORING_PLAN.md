# Twisky Refactoring Plan — Ground-Up Architecture

> **Date:** 2026-06-05
> **Status:** Planning
> **Scope:** Full project — architecture, code quality, testability, developer experience

---

## Executive Summary

Twisky is a macOS SwiftUI app that wraps Wine with a modern UI for running Windows games on Apple Silicon. The current codebase has solid domain logic but suffers from architectural problems that make it fragile, untestable, and hard to extend. This plan restructures the project around **clean architecture principles**, **dependency injection**, and **modular boundaries** — all while preserving existing functionality.

### Top 7 Problems

| # | Problem | Impact |
|---|---------|--------|
| 1 | **Singleton abuse** — 6+ static singletons (`BottleData`, `BottleVM`, `SetupService`, `TwiskyLogger`, `SteamLibraryScanner`, `GPTKDetector`) | Impossible to unit test; tight coupling everywhere |
| 2 | **Wine.swift is 821 lines** — Wine discovery, installation, prefix management, program execution all in one file | Unmaintainable; violates SRP |
| 3 | **No dependency injection** — UI directly calls static singletons | No test doubles; no configurability |
| 4 | **Silent failure patterns** — `try?`, `return []`, `return nil` everywhere | Bugs silently swallowed; no user feedback |
| 5 | **Bottle struct is a god object** — Computes paths, checks Steam, reads registry, owns template presets | Violates SRP; hard to mock |
| 6 | **SetupView is 679 lines** — Detection + installation + UI state all in one view | Unreadable; impossible to test |
| 7 | **No migration system** — `bottles.json` has no versioning | Future schema changes will corrupt user data |

---

## Phase 1: Foundation — Dependency Injection & Architecture

**Goal:** Replace all singletons with injectable protocols. Establish clean architecture boundaries.

### 1.1 Define Core Protocols (`TwiskyKit/`)

Create a `Protocol` folder (or keep in domain layer) with these abstractions:

```
TwiskyKit/
├── Protocols/
│   ├── BottleStore.swift          // protocol BottleStore { load(), save(), create(), delete() }
│   ├── WineResolver.swift         // protocol WineResolver { resolve() -> URL? }
│   ├── WineInstaller.swift        // protocol WineInstaller { install(progress:) async throws }
│   ├── WinePrefixManager.swift    // protocol { initialize(), verifyBottleStructure() }
│   ├── ProgramLauncher.swift      // protocol { launch(program, bottle) -> ProcessHandle }
│   ├── SteamScanner.swift         // protocol { scan(bottle) -> [SteamGame] }
│   ├── GPUInfoProvider.swift      // protocol { detect() -> GPUInfo? }
│   ├── GPTKInfoProvider.swift     // protocol { detect() -> GPTKInfo? }
│   ├── LoggerProtocol.swift       // protocol { debug(), info(), warning(), error() }
│   └── ProcessHandle.swift        // protocol { pid, terminate(), waitForExit() }
```

Each existing singleton/class gets a protocol + an implementation. For example:

```swift
// Before (singleton)
public final class BottleData {
    public static func loadBottles() -> [Bottle] { ... }
    public static func saveBottles(_ bottles: [Bottle]) { ... }
}

// After (protocol + implementation)
public protocol BottleStore: Sendable {
    func loadBottles() async throws -> [Bottle]
    func saveBottles(_ bottles: [Bottle]) async throws
}

public final class JSONBottleStore: BottleStore {
    private let fileURL: URL
    public init(fileURL: URL) { self.fileURL = fileURL }
    // ...
}
```

### 1.2 Create Application Assembly / DI Container

A single `AppAssembly` type that wires everything together. In the SwiftUI app, inject it:

```swift
@main
struct TwiskyApp: App {
    @StateObject private var assembly = AppAssembly()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(assembly.bottleVM)
                .environmentObject(assembly.steamVM)
        }
    }
}

final class AppAssembly: ObservableObject, @unchecked Sendable {
    let bottleStore: BottleStore
    let wineResolver: WineResolver
    let wineInstaller: WineInstaller
    let bottleVM: BottleVM
    let steamVM: SteamVM

    init() {
        let fileURL = FileManager.default.twiskySupportDirectory.appendingPathComponent("bottles.json")
        self.bottleStore = JSONBottleStore(fileURL: fileURL)
        self.wineResolver = SystemWineResolver()
        self.wineInstaller = HomebrewWineInstaller()
        self.bottleVM = BottleVM(bottleStore: bottleStore)
        self.steamVM = SteamVM(scanner: SteamLibraryScanner())
    }
}
```

### 1.3 Replace `TwiskyLogger` with `os.Logger`

The custom `TwiskyLogger` singleton duplicates `os.Logger` and adds file I/O. Replace with:

```swift
// Protocol
public protocol TwiskyLogger: Sendable {
    func debug(_ message: String, file: String, line: Int, function: String)
    func info(_ message: String, file: String, line: Int, function: String)
    func warning(_ message: String, file: String, line: Int, function: String)
    func error(_ message: String, file: String, line: Int, function: String)
}

// Implementation wrapping os.Logger + optional file sink
public final class FileBackedLogger: TwiskyLogger {
    private let osLogger: Logger
    private let fileSink: FileLogSink?
    // ...
}
```

The SwiftUI app passes `FileBackedLogger` into all components. No more `TwiskyLogger.shared`.

### 1.4 Extract `Bottle` Path Logic

`Bottle` currently computes `winePrefixPath`, `steamPath`, `registryDLLPath`, and `driveCProgramsPath`. Move path computation to a `BottlePathProvider` protocol:

```swift
public protocol BottlePathProvider: Sendable {
    func winePrefixPath(for bottle: Bottle) -> URL
    func steamPath(for bottle: Bottle) -> URL?
    func driveCProgramsPath(for bottle: Bottle) -> URL
    func registryDLLPath(for bottle: Bottle) -> String?
}

public final class DefaultBottlePathProvider: BottlePathProvider {
    public func winePrefixPath(for bottle: Bottle) -> URL {
        FileManager.default.twiskySupportDirectory
            .appendingPathComponent("Bottles")
            .appendingPathComponent(bottle.id.uuidString)
    }
    // ...
}
```

`Bottle` becomes a pure data struct. No file system knowledge.

### Deliverables for Phase 1
- [ ] All 10+ protocols defined
- [ ] `AppAssembly` DI container
- [ ] `BottleData` → `JSONBottleStore` + `BottleStore` protocol
- [ ] `BottleVM` refactored to accept `BottleStore` (no more singleton)
- [ ] `TwiskyLogger` → `FileBackedLogger` + `TwiskyLogger` protocol
- [ ] `Bottle` path logic extracted to `BottlePathProvider`
- [ ] All existing tests still pass
- [ ] App still builds and runs

---

## Phase 2: Wine Module — Split Wine.swift

**Goal:** Break 821-line `Wine.swift` into focused, testable modules.

### 2.1 New Directory Structure

```
TwiskyKit/Wine/
├── WineResolver.swift          // Find wine binary on system (replaces findWinePath, knownPaths)
├── WineInstaller.swift         // Homebrew install with progress (replaces installWineViaHomebrew)
├── WinePrefixManager.swift     // Initialize prefix, verify structure (replaces initializePrefix, verifyBottleStructure)
├── WineProcess.swift           // Run programs via Wine (replaces Wine = WhiskyWineInstaller2 + runProgram)
├── WineVersion.swift           // WineVersion, WineVerification, WineDiagnostics types
├── WineEnvironment.swift       // Build env vars for Wine (WINEPREFIX, WINEDLLOVERRIDES, etc.)
└── WineError.swift             // All Wine-related errors
```

### 2.2 WineResolver

```swift
public protocol WineResolver: Sendable {
    func resolve() async -> WineVersion?
}

public final class SystemWineResolver: WineResolver {
    // Searches knownPaths, Homebrew Cellar/Caskroom, app bundles
    // Returns WineVersion with path and version string
}
```

### 2.3 WineInstaller

```swift
public protocol WineInstaller: Sendable {
    var progress: AsyncStream<InstallProgress> { get }
    func install(progressHandler: @escaping (InstallProgress) -> Void) async throws
    func diagnose() async -> WineDiagnostics
}

public final class HomebrewWineInstaller: WineInstaller {
    // Phase classification: preparing, fetching, downloading, installing, pouring, done
    // Cask selection: wine-stable, wine@devel, wine@staging
}
```

### 2.4 WineProcess (New — replaces inline process launching)

```swift
public protocol ProcessHandle: Sendable {
    var pid: pid_t { get }
    func terminate()
    func waitForExit() async throws -> Int32
}

public protocol WineProcess: Sendable {
    func launch(
        bottle: Bottle,
        program: Program,
        executable: URL,
        arguments: [String]
    ) async throws -> ProcessHandle
}

public final class DefaultWineProcess: WineProcess {
    private let pathProvider: BottlePathProvider
    private let envBuilder: WineEnvironmentBuilder

    func launch(...) async throws -> ProcessHandle {
        // Builds environment, creates Process, sets up pipes, returns handle
    }
}
```

### 2.5 WineEnvironment

```swift
public struct WineEnvironment {
    public var winePrefix: URL
    public var syncMode: SyncMode
    public var graphicsLayer: GraphicsLayer
    public var metalHud: Bool
    public var metalFX: Bool
    public var avx: Bool
    public var dxvk: Bool
    public var dxvkAsync: Bool
    public var dxvkHud: DXVKHUD
    public var customEnvVars: [String: String]

    public func buildEnvironmentVariables() -> [String: String]
}
```

### Deliverables for Phase 2
- [ ] 7 new files replacing Wine.swift
- [ ] `Wine.swift` deleted
- [ ] All Wine-related tests pass
- [ ] `ProcessHandle` protocol with implementation
- [ ] `WineEnvironment` builds correct env vars for all configurations

---

## Phase 3: Steam & PE Modules

**Goal:** Improve Steam scanning architecture and consolidate PE parsing.

### 3.1 Steam Module

```
TwiskyKit/Steam/
├── SteamScanner.swift           // protocol + implementation
├── SteamLibraryScanner.swift    // Multi-library folder scanning
├── VDFParser.swift              // (keep as-is, well-tested)
├── SteamGame.swift              // (keep as-is)
├── APITypeDetector.swift        // DLL-based API type detection (extract from SteamLibraryScanner)
└── SteamHelper.swift            // (merge into SteamScanner or remove)
```

Extract `APITypeDetector` from `SteamLibraryScanner`:

```swift
public protocol APITypeDetector: Sendable {
    func detectAPIType(in directory: URL) -> SteamGame.APIType
}

public final class DLLAPITypeDetector: APITypeDetector {
    // Scans for d3d12.dll, d3d11.dll, d3d9.dll, vulkan-1.dll
}
```

### 3.2 PE Module Consolidation

Current PE files are fragmented across 9 files. Consolidate to:

```
TwiskyKit/PE/
├── PEFile.swift                 // Main PEFile struct + init from URL/FileHandle
├── PEError.swift                // PEError type
├── PEHeader.swift               // DOS header + PE signature + COFF header + Optional header (combined)
├── PESection.swift              // Section table
├── ResourceDirectory.swift      // RSRC directory + entries + data entries (combined)
├── IconExtractor.swift          // bestIcon() logic extracted into standalone
└── BitmapInfo.swift             // BitmapInfoHeader + pixel rendering
```

The icon extraction logic (`bestIcon()`) is the primary consumer. Make it a standalone service:

```swift
public protocol IconExtractor: Sendable {
    func extractIcon(from peFile: PEFile, size: CGSize) -> NSImage?
}
```

### Deliverables for Phase 3
- [ ] `APITypeDetector` protocol extracted
- [ ] PE module consolidated from 9 files to 7 focused files
- [ ] `IconExtractor` protocol
- [ ] All PE tests pass
- [ ] All Steam tests pass

---

## Phase 4: UI Layer — Decompose Large Views

**Goal:** Break monolithic views into composable, testable components.

### 4.1 Decompose SetupView (679 lines → ~150 per sub-view)

```
Twisky/Views/Setup/
├── SetupView.swift              // Orchestrator: step management, navigation
├── SetupViewModel.swift         // @ObservableObject with detection/install state
├── SetupSteps/
│   ├── WelcomeStepView.swift    // GPU info, Rosetta status, GPTK status
│   ├── RosettaStepView.swift    // Rosetta 2 info screen
│   ├── WineInstallStepView.swift // Progress bar, skip button
│   └── CompleteStepView.swift   // Bottle details, system readiness
└── Components/
    ├── SystemStatusRow.swift    // Reusable status indicator row
    ├── InstallProgressView.swift // Progress bar + phase label
    └── FailedStatusView.swift   // Retry + diagnostics copy
```

Extract `SetupViewModel`:

```swift
@MainActor
final class SetupViewModel: ObservableObject {
    @Published var step: SetupStep = .welcome
    @Published var gpuInfo: GPUInfo?
    @Published var gptkInfo: GPTKInfo?
    @Published var wineVerification: WineVerification?
    @Published var isInstalling = false
    @Published var installProgress: Double = 0
    @Published var installPhase: InstallPhase = .preparing
    @Published var createdBottle: Bottle?
    @Published var systemInfo: SystemInfo?

    private let systemDetector: SystemDetector
    private let wineInstaller: WineInstaller
    private let bottleCreator: BottleCreator

    func detectSystem() async { ... }
    func installWine(progressHandler: @escaping (InstallProgress) -> Void) async throws { ... }
    func createBottle(name: String, template: BottleTemplate) async { ... }
}
```

### 4.2 SteamTab Decomposition

```
Twisky/Views/Steam/
├── SteamTab.swift               // Tab root
├── SteamViewModel.swift         // @Published games, filters, search state
├── SteamGridView.swift          // Grid layout of GameCardView
├── SteamListView.swift          // List layout of GameCardView
├── GameCardView.swift           // (keep, small)
├── GameDetailSheet.swift        // (keep, small)
├── SteamFilterBar.swift         // Category filters + search
└── SteamSetupSheet.swift        // (keep, small)
```

### 4.3 BottleDetailView Decomposition

```
Twisky/Views/Bottle/
├── BottleDetailView.swift       // Orchestrator
├── BottleViewModel.swift        // @Published programs, selectedProgram, actions
├── ProgramList.swift            // List of ProgramRow
├── ProgramRow.swift             // Program card with launch button
├── BottleConfigSheet.swift      // Config view as sheet
└── WinetricksSheet.swift        // Winetricks as sheet
```

### Deliverables for Phase 4
- [ ] SetupView split into 4 step views + view model
- [ ] SteamTab split into grid/list/filter views + view model
- [ ] BottleDetailView split into program list + config sheet
- [ ] All views still function identically
- [ ] No user-visible behavior changes

---

## Phase 5: Data Layer — Migration & Persistence

**Goal:** Add versioned data migration, atomic writes, and better error handling.

### 5.1 Versioned Bottle Schema

```swift
public enum BottleSchemaVersion: Int, Codable {
    case v1 = 1  // Current schema
    case v2 = 2  // Future: add program metadata, settings versioning
}

public struct BottleManifest: Codable, Sendable {
    public let schemaVersion: BottleSchemaVersion
    public let bottles: [Bottle]
    public let metadata: BottleStoreMetadata
}

public struct BottleStoreMetadata: Codable, Sendable {
    public let createdAt: Date
    public let updatedAt: Date
    public let migratedFrom: BottleSchemaVersion?
}
```

### 5.2 Migration System

```swift
public protocol BottleMigrator: Sendable {
    func migrate(from version: BottleSchemaVersion, to current: BottleSchemaVersion) async throws -> [Bottle]
}

public final class DefaultBottleMigrator: BottleMigrator {
    public func migrate(from version: BottleSchemaVersion, to current: BottleSchemaVersion) async throws -> [Bottle] {
        switch (version, current) {
        case (.v1, .v2):
            // Add default program metadata, normalize settings
            return bottles
        default:
            return bottles  // No-op for same version
        }
    }
}
```

### 5.3 Atomic Write with Rollback

```swift
public final class JSONBottleStore: BottleStore {
    private let fileURL: URL
    private let backupURL: URL
    private let migrator: BottleMigrator?

    public func saveBottles(_ bottles: [Bottle]) async throws {
        let manifest = BottleManifest(
            schemaVersion: .v2,
            bottles: bottles,
            metadata: BottleStoreMetadata(
                createdAt: metadata?.createdAt ?? Date(),
                updatedAt: Date(),
                migratedFrom: metadata?.migratedFrom
            )
        )
        // Write to temp file, then atomically rename
        let tempURL = fileURL.appendingPathExtension("tmp")
        try JSONEncoder().encode(manifest).write(to: tempURL)
        try FileManager.default.moveItem(at: tempURL, to: fileURL)
    }
}
```

### 5.4 Error Handling Overhaul

Replace all silent failures:

| Before | After |
|--------|-------|
| `try? Data(contentsOf: url)` | `try Data(contentsOf: url)` with `BottleStoreError.loadFailed` |
| `try? FileManager.default.removeItem(at: path)` | `try FileManager.default.removeItem(at: path)` with `BottleStoreError.deleteFailed` |
| `return []` on failure | `throw BottleStoreError.emptyResult(reason: "...")` |
| `try? fileHandle.close()` | `try fileHandle.close()` in do-catch with logging |

Define error types:

```swift
public enum BottleStoreError: LocalizedError {
    case fileNotFound(URL)
    case decodeFailed(URL, Error)
    case encodeFailed(URL, Error)
    case moveFailed(source: URL, destination: URL, Error)
    case deleteFailed(URL, Error)
    case directoryCreationFailed(URL, Error)
}

public enum WineError: LocalizedError {
    case notFound
    case versionMismatch(expected: String, found: String)
    case prefixInitializationFailed(URL, Error)
    case processLaunchFailed(URL, Error)
    case processTerminated(pid: pid_t, exitCode: Int32)
    case homebrewNotFound
    case installationFailed(phase: InstallPhase, Error)
}

public enum SteamError: LocalizedError {
    case libraryNotFound(URL)
    case manifestParseFailed(URL, Error)
    case gameScanFailed(URL, Error)
}
```

### Deliverables for Phase 5
- [ ] `BottleSchemaVersion` + `BottleManifest` + `BottleStoreMetadata`
- [ ] `BottleMigrator` protocol + `DefaultBottleMigrator`
- [ ] `JSONBottleStore` uses atomic writes
- [ ] All `try?` replaced with proper error handling
- [ ] `BottleStoreError`, `WineError`, `SteamError` defined
- [ ] All error propagation tested

---

## Phase 6: Process Supervision & Launch Infrastructure

**Goal:** Replace bare `Process` calls with supervised process management.

### 6.1 ProcessHandle Protocol + Implementation

```swift
public protocol ProcessHandle: Sendable {
    var pid: pid_t { get }
    var isRunning: Bool { get }
    func terminate() async
    func waitForExit() async throws -> Int32
    func outputHandler(_ handler: @escaping (String) -> Void)
    func errorHandler(_ handler: @escaping (String) -> Void)
}

public final class DefaultProcessHandle: ProcessHandle {
    private let process: Process
    private let outputLock = NSLock()
    private var outputHandlers: [(String) -> Void] = []
    private var errorHandlers: [(String) -> Void] = []

    public func outputHandler(_ handler: @escaping (String) -> Void) {
        outputLock.lock(); defer { outputLock.unlock() }
        outputHandlers.append(handler)
    }

    public func errorHandler(_ handler: @escaping (String) -> Void) {
        outputLock.lock(); defer { outputLock.unlock() }
        errorHandlers.append(handler)
    }
}
```

### 6.2 WineProcess Implementation

```swift
public final class DefaultWineProcess: WineProcess {
    private let pathProvider: BottlePathProvider
    private let envBuilder: WineEnvironmentBuilder

    public func launch(
        bottle: Bottle,
        program: Program,
        executable: URL,
        arguments: [String]
    ) async throws -> ProcessHandle {
        let env = WineEnvironment(
            winePrefix: pathProvider.winePrefixPath(for: bottle),
            syncMode: bottle.settings.syncMode,
            graphicsLayer: bottle.settings.graphicsLayer,
            metalHud: bottle.settings.metalHud,
            metalFX: bottle.settings.metalFX,
            avx: bottle.settings.avx,
            dxvk: bottle.settings.dxvk,
            dxvkAsync: bottle.settings.dxvkAsync,
            dxvkHud: bottle.settings.dxvkHud,
            customEnvVars: program.settings?.envVars ?? [:]
        )

        let process = Process()
        process.executableURL = wineBinary
        process.arguments = buildWineArguments(executable, arguments: arguments)
        process.environment = env.buildEnvironmentVariables()

        // Set up pipe for stdout/stderr
        // Return DefaultProcessHandle wrapping the Process
    }
}
```

### 6.3 Process Registry

```swift
@MainActor
final class ProcessRegistry: ObservableObject {
    @Published var activeProcesses: [ProcessInfo] = []

    private let handles: NSHashTable<ProcessHandle> = .weakObjects()

    func register(_ handle: ProcessHandle) {
        handles.add(handle)
        activeProcesses.append(ProcessInfo(pid: handle.pid, state: .running))
    }

    func unregister(_ handle: ProcessHandle) {
        handles.removeObject(handle)
        activeProcesses.removeAll { $0.pid == handle.pid }
    }
}
```

### Deliverables for Phase 6
- [ ] `ProcessHandle` protocol + `DefaultProcessHandle`
- [ ] `WineProcess` implementation using `ProcessHandle`
- [ ] `ProcessRegistry` for tracking active processes
- [ ] `Process+Extensions.swift` deleted (replaced by proper protocol)
- [ ] Wine program execution still works end-to-end

---

## Phase 7: CLI Enhancement & Testing

**Goal:** Make CLI a first-class citizen and significantly expand test coverage.

### 7.1 Extended CLI Subcommands

```
twisky list                          # List bottles (existing)
twisky create <name> [--template]    # Create bottle (existing)
twisky delete <name>                 # Delete bottle (existing)
twisky gptk-status                   # Check GPTK (existing)

# New subcommands:
twisky bottles --json                # List bottles as JSON
twisky programs <bottle>             # List programs in bottle
twisky launch <bottle> <program>     # Launch a program from CLI
twisky wine-version                  # Show Wine version
twisky wine-path                     # Show Wine binary path
twisky diagnose                      # Full system diagnostics
twisky logs [--tail N]              # Show recent logs
twisky export <bottle> --output .    # Export bottle as tarball
twisky import --input .             # Import bottle from tarball
```

### 7.2 Test Expansion

Current: 3 test files, ~45 tests total.

Target: 8+ test files, 100+ tests.

```
Tests/TwiskyKitTests/
├── VDFParserTests.swift            // 10 tests (keep)
├── PEFileTests.swift               // 6 tests (keep)
├── WineVerificationTests.swift     // 9 tests (keep)
├── BottleTests.swift               // NEW: Bottle creation, hashing, encoding
├── BottleSettingsTests.swift       // NEW: Settings defaults, encoding, equality
├── WineEnvironmentTests.swift      // NEW: Env var building for all configs
├── WineResolverTests.swift         // NEW: Path resolution (mockable)
├── BottleStoreTests.swift          // NEW: Atomic writes, migration, error cases
├── SteamScannerTests.swift         // NEW: Game scanning with mock filesystem
├── APITypeDetectorTests.swift      // NEW: DLL detection logic
├── IconExtractorTests.swift        // NEW: Icon extraction from PE
└── WinetricksTests.swift           // NEW: Verb parsing (if applicable)
```

### 7.3 Mock Infrastructure

```swift
// Tests/Mocks/
├── MockBottleStore.swift
├── MockWineResolver.swift
├── MockWineInstaller.swift
├── MockProcessHandle.swift
├── MockBottlePathProvider.swift
└── MockLogger.swift
```

### Deliverables for Phase 7
- [ ] 5+ new CLI subcommands
- [ ] 5+ new test files with 55+ new tests
- [ ] Mock infrastructure for all protocols
- [ ] Test coverage for error paths

---

## Phase 8: Build System & Developer Experience

**Goal:** Improve build reliability, add CI, and streamline development.

### 8.1 Makefile Improvements

```makefile
# New targets:
make test          # Run all tests (swift test)
make lint          # SwiftLint (if added)
make format        # swift format --inplace
make diagnose      # Run twisky diagnose from CLI
make doctor        # Check system requirements (Rosetta, Homebrew, Wine, GPTK)
```

### 8.2 CI Pipeline (GitHub Actions)

```yaml
# .github/workflows/ci.yml
name: CI
on: [push, pull_request]
jobs:
  build:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build
        run: swift build -c release
      - name: Test
        run: swift test
      - name: Assemble App
        run: make app
  cli:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build CLI
        run: swift build -c release --product TwiskyCmd
      - name: Test CLI
        run: .build/debug/TwiskyCmd list || true  # Should handle no bottles gracefully
```

### 8.3 Code Formatting

Add `.swift-format` configuration and a `make format` target. Consider adding SwiftLint for additional style enforcement.

### Deliverables for Phase 8
- [ ] `make test`, `make lint`, `make format`, `make doctor` targets
- [ ] GitHub Actions CI with build + test jobs
- [ ] `.swift-format` configuration
- [ ] Clean build on fresh checkout

---

## Target Directory Structure (Post-Refactor)

```
Twisky/
├── Package.swift
├── Makefile
├── AGENTS.md
├── PROGRESS.md
├── .swift-format
├── .github/workflows/ci.yml
├── Sources/
│   ├── Twisky/                          # SwiftUI app
│   │   ├── TwiskyApp.swift              # @main, AppAssembly wiring
│   │   ├── Views/
│   │   │   ├── ContentView.swift
│   │   │   ├── BottlesTab.swift
│   │   │   ├── SettingsContentTab.swift
│   │   │   ├── Setup/
│   │   │   │   ├── SetupView.swift              # Orchestrator (~80 lines)
│   │   │   │   ├── SetupViewModel.swift         # State management
│   │   │   │   ├── SetupSteps/
│   │   │   │   │   ├── WelcomeStepView.swift
│   │   │   │   │   ├── RosettaStepView.swift
│   │   │   │   │   ├── WineInstallStepView.swift
│   │   │   │   │   └── CompleteStepView.swift
│   │   │   │   └── Components/
│   │   │   │       ├── SystemStatusRow.swift
│   │   │   │       ├── InstallProgressView.swift
│   │   │   │       └── FailedStatusView.swift
│   │   │   ├── Bottle/
│   │   │   │   ├── BottleDetailView.swift
│   │   │   │   ├── BottleViewModel.swift
│   │   │   │   ├── ProgramList.swift
│   │   │   │   ├── ProgramRow.swift
│   │   │   │   ├── BottleConfigSheet.swift
│   │   │   │   ├── WinetricksSheet.swift
│   │   │   │   └── BottleCreationView.swift
│   │   │   ├── Steam/
│   │   │   │   ├── SteamTab.swift
│   │   │   │   ├── SteamViewModel.swift
│   │   │   │   ├── SteamGridView.swift
│   │   │   │   ├── SteamListView.swift
│   │   │   │   ├── SteamFilterBar.swift
│   │   │   │   ├── GameCardView.swift
│   │   │   │   ├── GameDetailSheet.swift
│   │   │   │   └── SteamSetupSheet.swift
│   │   │   └── Common/
│   │   │       ├── BottomBar.swift
│   │   │       └── ActionView.swift
│   │   └── ViewModels/
│   │       └── (moved to Views/ or kept here)
│   ├── TwiskyKit/                       # Shared framework
│   │   ├── Protocols/
│   │   │   ├── BottleStore.swift
│   │   │   ├── WineResolver.swift
│   │   │   ├── WineInstaller.swift
│   │   │   ├── WinePrefixManager.swift
│   │   │   ├── WineProcess.swift
│   │   │   ├── ProcessHandle.swift
│   │   │   ├── SteamScanner.swift
│   │   │   ├── APITypeDetector.swift
│   │   │   ├── GPUInfoProvider.swift
│   │   │   ├── GPTKInfoProvider.swift
│   │   │   ├── BottlePathProvider.swift
│   │   │   ├── IconExtractor.swift
│   │   │   └── TwiskyLogger.swift
│   │   ├── Wine/
│   │   │   ├── WineResolver.swift       // SystemWineResolver impl
│   │   │   ├── WineInstaller.swift      // HomebrewWineInstaller impl
│   │   │   ├── WinePrefixManager.swift  // WinePrefixManager impl
│   │   │   ├── WineProcess.swift        // DefaultWineProcess impl
│   │   │   ├── WineEnvironment.swift    // WineEnvironment + builder
│   │   │   ├── WineVersion.swift        // WineVersion, WineVerification, WineDiagnostics
│   │   │   └── WineError.swift          // WineError enum
│   │   ├── Bottle/
│   │   │   ├── Bottle.swift             // Pure data struct (no path logic)
│   │   │   ├── BottleSettings.swift     // Settings, Program, ProgramSettings
│   │   │   └── BottleTemplate.swift     // BottleTemplate enum
│   │   ├── Persistence/
│   │   │   ├── BottleStore.swift        // JSONBottleStore impl
│   │   │   ├── BottleMigration.swift    // DefaultBottleMigrator impl
│   │   │   └── BottleSchema.swift       // BottleManifest, BottleStoreMetadata
│   │   ├── Steam/
│   │   │   ├── SteamScanner.swift       // SteamLibraryScanner impl
│   │   │   ├── VDFParser.swift          // (unchanged)
│   │   │   ├── SteamGame.swift          // (unchanged)
│   │   │   └── APITypeDetector.swift    // DLLAPITypeDetector impl
│   │   ├── Graphics/
│   │   │   ├── GPTKDetector.swift       // GPTKInfoProvider impl
│   │   │   ├── D3DMetalConfig.swift     // (unchanged)
│   │   │   └── DXMTConfig.swift         // (unchanged)
│   │   ├── PE/
│   │   │   ├── PEFile.swift
│   │   │   ├── PEError.swift
│   │   │   ├── PEHeader.swift
│   │   │   ├── PESection.swift
│   │   │   ├── ResourceDirectory.swift
│   │   │   ├── IconExtractor.swift      // IconExtractor impl
│   │   │   └── BitmapInfo.swift
│   │   ├── Utils/
│   │   │   ├── GPUDetector.swift        // GPUInfoProvider impl
│   │   │   ├── Rosetta2.swift
│   │   │   ├── Winetricks.swift
│   │   │   └── Tar.swift
│   │   └── Extensions/
│   │       ├── FileManager+Extensions.swift
│   │       ├── FileHandle+Extensions.swift
│   │       ├── URL+Extensions.swift
│   │       ├── Bundle+Extensions.swift
│   │       └── Program+Extensions.swift
│   └── TwiskyCmd/
│       └── Main.swift                   // Extended CLI
├── Tests/
│   └── TwiskyKitTests/
│       ├── VDFParserTests.swift
│       ├── PEFileTests.swift
│       ├── WineVerificationTests.swift
│       ├── BottleTests.swift
│       ├── BottleSettingsTests.swift
│       ├── WineEnvironmentTests.swift
│       ├── WineResolverTests.swift
│       ├── BottleStoreTests.swift
│       ├── SteamScannerTests.swift
│       ├── APITypeDetectorTests.swift
│       ├── IconExtractorTests.swift
│       └── (Mocks/)
├── scripts/
│   ├── build-app.sh
│   └── build-release.sh
├── Formula/
│   └── twisky.rb
└── Resources/
    └── (app resources)
```

---

## Execution Strategy

### Order of Operations

Execute phases sequentially in order: **1 → 2 → 3 → 4 → 5 → 6 → 7 → 8**

Each phase must:
1. Build without errors (`swift build`)
2. Pass all existing tests (`swift test`)
3. Not change user-visible behavior
4. Update PROGRESS.md with completion status

### Parallelization Opportunities

- **Phase 3** (Steam + PE) can start after Phase 1 (protocols) since it only needs the `APITypeDetector` and `IconExtractor` protocols
- **Phase 4** (UI) can start after Phase 1 since it only needs the DI container, not the Wine module
- **Phase 7** (CLI) can start after Phase 1 since CLI only needs `BottleStore` and `WineResolver`

### Risk Mitigation

| Risk | Mitigation |
|------|-----------|
| Breaking existing bottles.json | Migration system in Phase 5 is forward-compatible; v1 data loads as v1 and migrates on write |
| Wine execution regression | Wine module (Phase 2) is tested in isolation before integration with UI |
| Setup flow regression | SetupView decomposition (Phase 4) preserves step logic; each step is independently testable |
| Loss of functionality | Each phase must pass all existing tests before proceeding |

---

## Metrics for Success

| Metric | Before | Target |
|--------|--------|--------|
| Largest single file | Wine.swift (821 lines) | <300 lines |
| Largest single view | SetupView (679 lines) | <150 lines |
| Singleton count | 6+ | 0 (all injectable) |
| Test files | 3 | 12+ |
| Test count | ~45 | 100+ |
| Protocol coverage | 0 | 13+ |
| Error types | 1 (BottleDataError) | 3 (BottleStoreError, WineError, SteamError) |
| Data migration | None | Versioned with fallback |
| Process management | Basic Process calls | Supervised ProcessHandle protocol |

---

## What This Does NOT Do

- **Does not change the Wine binary** — still uses Homebrew wine-stable
- **Does not change the app icon or branding** — "Twisky" name is correct
- **Does not add new features** — this is purely architectural refactoring
- **Does not require Xcode** — stays SPM + Makefile
- **Does not change the data format** — bottles.json remains JSON, with migration wrapper
