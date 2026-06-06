import SwiftUI

struct ContentView: View {
    @Binding var selectedTab: TwiskyApp.Tab
    @Binding var showSetup: Bool

    var body: some View {
        VStack(spacing: 0) {
            tabBar

            switch selectedTab {
            case .bottles:
                BottlesTab()
            case .steam:
                SteamTab()
            case .settings:
                SettingsContentTab()
            }
        }
    }

    private var tabBar: some View {
        Picker("View", selection: $selectedTab) {
            ForEach(TwiskyApp.Tab.allCases) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.regularMaterial)
    }
}
