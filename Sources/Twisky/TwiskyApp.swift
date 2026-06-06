import SwiftUI
import TwiskyKit

@main
struct TwiskyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var showSetup = false
    @State private var selectedTab: Tab = .bottles

    enum Tab: String, CaseIterable, Identifiable {
        case bottles = "Bottles"
        case steam = "Steam Library"
        case settings = "Settings"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .bottles: "wineglass"
            case .steam: "gamecontroller"
            case .settings: "gearshape"
            }
        }
    }

    init() {
        twiskyLogger.info("Twisky app launching")
    }

    var body: some Scene {
        WindowGroup {
            ContentView(selectedTab: $selectedTab, showSetup: $showSetup)
                .frame(minWidth: 800, minHeight: 500)
                .environmentObject(BottleVM.shared)
                .onAppear {
                    twiskyLogger.info("Main window appeared")
                    if !WhiskyWineInstaller.isWhiskyWineInstalled() {
                        twiskyLogger.info("Wine not installed, showing setup")
                        showSetup = true
                    }
                }
                .sheet(isPresented: $showSetup) {
                    SetupView(showSetup: $showSetup)
                }
        }
        .defaultSize(width: 1000, height: 650)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates") {}
            }
            CommandGroup(replacing: .newItem) {}
            CommandGroup(before: .systemServices) {
                Button("Install Program...") {}
                    .keyboardShortcut("o", modifiers: .command)
                Button("New Bottle") {}
                    .keyboardShortcut("n", modifiers: .command)
            }
            CommandMenu("Bottle") {
                Button("Play") {}
                    .keyboardShortcut(.return, modifiers: .command)
                Button("Open Terminal") {}
                    .keyboardShortcut("t", modifiers: .command)
                Divider()
                Button("Configure...") {}
                    .keyboardShortcut(",", modifiers: [.command, .shift])
                Button("Open C: Drive") {}
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                Divider()
                Button("Terminate All Processes") {}
            }
            SidebarCommands()
            ToolbarCommands()
        }
        Settings {
            SettingsContentTab()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        .terminateNow
    }
}
