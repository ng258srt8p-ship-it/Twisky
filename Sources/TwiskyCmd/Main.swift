import ArgumentParser
import Foundation
import SemanticVersion
import SwiftyTextTable
import Progress
import TwiskyKit

@main
struct TwiskyCmd: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "twisky",
        abstract: "Manage Twisky bottles from the command line.",
        version: "0.1.0",
        subcommands: [
            List.self,
            Create.self,
            Delete.self,
            GPTKStatus.self,
        ]
    )
}

struct List: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "List all existing bottles."
    )

    func run() throws {
        let bottles = BottleData.loadBottles()
        guard !bottles.isEmpty else {
            print("No bottles found. Create one with `twisky create`.")
            return
        }
        for (index, bottle) in bottles.enumerated() {
            let windows = bottle.settings.windowsVersion.displayName
            let graphics = bottle.settings.graphicsLayer.displayName
            let programs = "\(bottle.programs.count)"
            print("  \(index + 1). \(bottle.name)  [\(windows)] [\(graphics)] [\(programs) programs]")
        }
    }
}

struct Create: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Create a new bottle."
    )

    @Argument(help: "Name for the new bottle.")
    var name: String

    @Option(help: "Template: standard, gaming, or steam")
    var template: String = "standard"

    func run() throws {
        let templateChoice: BottleTemplate
        switch template.lowercased() {
        case "steam": templateChoice = .steam
        case "gaming": templateChoice = .gaming
        default: templateChoice = .standard
        }
        let bottle = Bottle(name: name, settings: templateChoice.settings)
        var bottles = BottleData.loadBottles()
        bottles.append(bottle)
BottleData.saveBottles(bottles)
        print("Created bottle '\(name)' with \(templateChoice.rawValue) template.")
      }
}

struct Delete: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Delete a bottle and remove it from disk."
    )

    @Argument(help: "Name of the bottle to delete.")
    var name: String

    func run() throws {
        var bottles = BottleData.loadBottles()
        let initialCount = bottles.count
        bottles.removeAll { $0.name == name }
        guard bottles.count < initialCount else {
            print("No bottle named '\(name)' found.")
            throw ExitCode.failure
        }
BottleData.saveBottles(bottles)
        print("Deleted bottle '\(name)'.")
       }
}

struct GPTKStatus: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Check Game Porting Toolkit installation status."
    )

    func run() throws {
        if let wineURL = WhiskyWineInstaller.wineURL {
            print("Wine found at: \(wineURL.path)")
        } else {
            print("Wine not found. Install via `brew install wine@devel`.")
        }
        let gptkPaths = [
            "/Applications/Game Porting Toolkit.app",
            "/opt/homebrew/bin/game-porting-toolkit",
        ]
        for path in gptkPaths {
            if FileManager.default.fileExists(atPath: path) {
                print("GPTK found at: \(path)")
            }
        }
    }
}
