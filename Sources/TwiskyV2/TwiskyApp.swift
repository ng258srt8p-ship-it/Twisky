import SwiftUI

@main
struct TwiskyApp: App {
    @StateObject private var bottleVM = BottleVM()
    @State private var selectedTab = 0

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bottleVM)
                .frame(minWidth: 900, minHeight: 600)
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Bottle") {
                Button("New Bottle") {
                    bottleVM.showCreateSheet = true
                }
                .disabled(bottleVM.isCreatingBottle)
                Divider()
                Button("Refresh Steam") {
                    bottleVM.refreshSteam()
                }
                .disabled(bottleVM.selectedBottle == nil)
            }
        }
    }
}
