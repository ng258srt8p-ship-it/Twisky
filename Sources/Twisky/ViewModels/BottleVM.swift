import SwiftUI
import TwiskyKit

@MainActor
final class BottleVM: ObservableObject {
    static let shared = BottleVM()

     @Published private(set) var bottles: [Bottle] = []
     @Published var isLoading = false
     @Published var operationError: String?

    private init() {
        loadBottles()
     }

    func loadBottles() {
        isLoading = true
        operationError = nil
        twiskyLogger.info("Loading bottles")

        Task {
            let loaded = BottleData.loadBottles()
            await MainActor.run {
                self.bottles = loaded
                self.isLoading = false
             }
            twiskyLogger.info("Loaded \(loaded.count) bottles")
         }
      }

func createBottle(name: String, template: BottleTemplate = .standard, settings: BottleSettings? = nil) async -> Bottle {
        twiskyLogger.info("Creating bottle: \(name) with template \(template.rawValue)")
        let bottle = Bottle(name: name, settings: settings ?? template.settings)

        // Initialize Wine prefix BEFORE saving (fixes race condition)
        do {
            try await WhiskyWineInstaller.initializePrefix(prefix: bottle.winePrefixPath.path)
            twiskyLogger.info("Wine prefix initialized for bottle \(name)")
        } catch {
            twiskyLogger.error("Wine prefix initialization failed for \(name): \(error)")
            self.operationError = "Failed to initialize Wine prefix: \(error.localizedDescription)"
            throw error
        }

        // Only save after successful initialization
        await MainActor.run {
            self.bottles.append(bottle)
            BottleData.saveBottles(self.bottles)
        }
        twiskyLogger.info("Bottle \(name) created successfully")
        return bottle
    }

    func deleteBottle(_ bottle: Bottle) {
        twiskyLogger.info("Deleting bottle: \(bottle.name)")
        guard let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) else {
            twiskyLogger.warning("Bottle not found for deletion: \(bottle.name)")
            return
         }
        let removed = self.bottles.remove(at: index)
        BottleData.saveBottles(self.bottles)

        Task.detached { [removed] in
            do {
                try FileManager.default.removeItem(at: removed.winePrefixPath)
                twiskyLogger.info("Bottle \(removed.name) deleted successfully")
            } catch {
                twiskyLogger.error("Failed to delete bottle \(removed.name): \(error)")
                // Re-add the bottle to the list since deletion failed
                await MainActor.run {
                    self.bottles.insert(removed, at: index)
                    self.operationError = "Failed to delete bottle: \(error.localizedDescription)"
                }
            }
         }
      }

    func addProgram(_ program: Program, to bottle: Bottle) {
        twiskyLogger.info("Adding program: \(program.name) to bottle \(bottle.name)")
        guard let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) else {
            twiskyLogger.warning("Bottle not found for adding program: \(bottle.name)")
            return
         }
        var updated = self.bottles[index]
        updated.programs.append(program)
        BottleData.saveBottles(self.bottles)
      }

    func removeProgram(_ program: Program, from bottle: Bottle) {
        twiskyLogger.info("Removing program: \(program.name) from bottle \(bottle.name)")
        guard let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) else { return }
        var updated = self.bottles[index]
        updated.programs.removeAll { $0.id == program.id }
        BottleData.saveBottles(self.bottles)
      }

   func recordLaunch(of program: Program, in bottle: Bottle) {
        twiskyLogger.info("Recording launch of program: \(program.name) in bottle \(bottle.name)")
        guard let bottleIndex = self.bottles.firstIndex(where: { $0.id == bottle.id }),
              let programIndex = self.bottles[bottleIndex].programs.firstIndex(where: { $0.id == program.id }) else { return }
        var updatedBottle = self.bottles[bottleIndex]
        updatedBottle.programs[programIndex].lastLaunched = Date()
        updatedBottle.dateModified = Date()
        BottleData.saveBottles(self.bottles)
      }

    func renameBottle(_ bottle: Bottle, to newName: String) {
        twiskyLogger.info("Renaming bottle from \(bottle.name) to \(newName)")
        guard let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) else { return }
        var updated = self.bottles[index]
        updated.name = newName
          BottleData.saveBottles(self.bottles)
      }

    func updateBottle(_ bottle: Bottle) {
        twiskyLogger.info("Updating bottle: \(bottle.name)")
        guard let index = self.bottles.firstIndex(where: { $0.id == bottle.id }) else { return }
        self.bottles[index] = bottle
          BottleData.saveBottles(self.bottles)
      }
}
