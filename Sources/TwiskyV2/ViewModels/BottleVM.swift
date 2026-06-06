import TwiskyKitV2
import SwiftUI
import Combine

/// View model for managing bottles in Twisky.
@MainActor
class BottleVM: ObservableObject {
    @Published var bottles: [Bottle] = []
    @Published var selectedBottle: Bottle?
    @Published var selectedBottleId: String? {
        didSet {
            if let id = selectedBottleId {
                selectedBottle = bottles.first { $0.id.uuidString == id }
            } else {
                selectedBottle = nil
            }
        }
    }
    @Published var steamGames: [SteamGame] = []
    @Published var programs: [Program] = []
    @Published var isCreatingBottle = false
    @Published var showCreateSheet = false
    @Published var showError: Bool = false
    @Published var error: TwiskyError?

    private let bottleStore: BottleStore
    private let wineInstaller: WineInstaller
    private let wineProcess: WineProcess
    private let steamScanner: SteamLibraryScanner

    init(
        bottleStore: BottleStore = BottleStore(),
        wineInstaller: WineInstaller = WineInstaller(),
        wineProcess: WineProcess? = nil,
        steamScanner: SteamLibraryScanner = SteamLibraryScanner()
    ) {
        self.bottleStore = bottleStore
        self.wineInstaller = wineInstaller
        self.wineProcess = wineProcess ?? WineProcess(wineInstaller: wineInstaller)
        self.steamScanner = steamScanner
    }

    /// Load bottles from the store.
    func loadBottles() async {
        bottles = await bottleStore.getAllBottles()
    }

    /// Create a new bottle with the given name and settings.
    /// Fixed: Wine prefix is initialized BEFORE saving to disk.
    /// If initialization fails, the bottle is never persisted.
    func createBottle(name: String, winVersion: Bottle.WinVersion, template: Bottle.Template) async {
        isCreatingBottle = true
        defer { isCreatingBottle = false }

        do {
            let bottle = Bottle(
                name: name,
                winVersion: winVersion,
                settings: settingsForTemplate(template)
            )

            // Initialize the Wine prefix FIRST (before saving to disk)
            try await wineInstaller.initializePrefix(bottle: bottle)

            // Only save after successful initialization
            var savedBottle = bottle
            savedBottle.updatedAt = Date()
            try await bottleStore.createBottle(savedBottle)
            bottles.append(savedBottle)

            // Select the new bottle
            selectedBottleId = bottle.id.uuidString

        } catch {
            self.error = error as? TwiskyError ?? .bottleCreationFailed(error.localizedDescription)
            self.showError = true
        }
    }

    /// Delete a bottle by ID.
    func deleteBottle(_ id: String) async {
        do {
            _ = try await bottleStore.deleteBottle(id: id)
            bottles.removeAll { $0.id.uuidString == id }
            if selectedBottleId == id {
                selectedBottleId = nil
            }
        } catch {
            self.error = error as? TwiskyError ?? .bottleCreationFailed(error.localizedDescription)
            self.showError = true
        }
    }

    /// Update a bottle's settings.
    func updateBottleSettings(_ settings: BottleSettings) {
        guard let bottle = selectedBottle else { return }
        var updatedBottle = bottle
        updatedBottle.settings = settings
        updatedBottle.updatedAt = Date()

        Task.detached {
            do {
                try await self.bottleStore.updateBottle(updatedBottle)
                await MainActor.run {
                    if let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) {
                        self.bottles[index] = updatedBottle
                    }
                    self.selectedBottle = updatedBottle
                }
            } catch {
                await MainActor.run {
                    self.error = error as? TwiskyError ?? .bottleCreationFailed(error.localizedDescription)
                    self.showError = true
                }
            }
        }
    }

    /// Run a program in the selected bottle.
    func runProgram(_ program: Program) async {
        guard let bottle = selectedBottle else { return }

        do {
            let result = try await wineProcess.run(
                bottle: bottle,
                exePath: program.executablePath,
                args: ShellHelper.tokenize(program.arguments)
            )

            // Update last run time
            var updatedProgram = program
            updatedProgram.lastRun = Date()
            updatedProgram.runCount += 1

            // Update in programs list
            if let index = programs.firstIndex(where: { $0.id == program.id }) {
                programs[index] = updatedProgram
            }

            // Show result
            if !result.success {
                let name = URL(fileURLWithPath: program.executablePath).lastPathComponent
                self.error = .wineProcessFailed(name, exitCode: result.exitCode)
                self.showError = true
            }
        } catch {
            self.error = error as? TwiskyError ?? .wineProcessFailed("run", exitCode: nil)
            self.showError = true
        }
    }

    /// Refresh Steam games for the selected bottle.
    func refreshSteam() {
        guard let bottle = selectedBottle else { return }

        Task.detached {
            do {
                let games = try await self.steamScanner.scanGames(bottle: bottle)
                await MainActor.run {
                    self.steamGames = games
                }
            } catch {
                await MainActor.run {
                    self.error = error as? TwiskyError ?? .steamScanFailed(error.localizedDescription)
                    self.showError = true
                }
            }
        }
    }

    /// Get default settings for a bottle template.
    private func settingsForTemplate(_ template: Bottle.Template) -> BottleSettings {
        switch template {
        case .standard:
            return BottleSettings(
                graphics: GraphicsSettings(graphicsLayer: .auto),
                wine: WineSettings(syncMode: .native),
                performance: PerformanceSettings()
            )
        case .gaming:
            return BottleSettings(
                graphics: GraphicsSettings(
                    graphicsLayer: .d3dmetal,
                    resolutionWidth: 1920,
                    resolutionHeight: 1080
                ),
                wine: WineSettings(syncMode: .posix),
                performance: PerformanceSettings(cpuCount: 0, memoryMB: 0)
            )
        case .steam:
            return BottleSettings(
                graphics: GraphicsSettings(
                    graphicsLayer: .d3dmetal,
                    resolutionWidth: 1920,
                    resolutionHeight: 1080,
                    metalFXEnabled: true
                ),
                wine: WineSettings(syncMode: .posix),
                performance: PerformanceSettings(cpuCount: 0, memoryMB: 0)
            )
        }
    }
}
