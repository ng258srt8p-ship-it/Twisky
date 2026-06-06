import SwiftUI
import TwiskyKit

struct SteamTab: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var games: [SteamGame] = []
    @State private var steamBottle: Bottle?
    @State private var isLoading = false
    @State private var showSteamSetup = false
    @State private var selectedGame: SteamGame?
    @State private var selectedCategory: SteamCategory = .all
    @State private var searchText = ""
    @State private var viewMode: ViewMode = .grid
    @State private var loadError: String?

    private var steamInstalled: Bool { steamBottle != nil }

    enum SteamCategory: String, CaseIterable, Identifiable {
        case all = "All Games"
        case dx11 = "DirectX 11"
        case dx12 = "DirectX 12"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .all: "tray.full"
            case .dx11: "cpu"
            case .dx12: "cpu"
            }
        }
    }

    enum ViewMode: String, CaseIterable {
        case grid = "Grid"
        case list = "List"
    }

    var body: some View {
        Group {
            if steamInstalled {
                installedView
            } else {
                emptyView
            }
        }
        .sheet(isPresented: $showSteamSetup) {
            SteamSetupSheet(steamBottle: $steamBottle)
        }
        .onAppear {
            findSteam()
        }
        .onChange(of: steamBottle?.id) { _, _ in
            loadGames()
        }
    }

    private func findSteam() {
        steamBottle = bottleVM.bottles.first { SteamHelper.isSteamInstalled(bottle: $0) }
        if steamBottle != nil {
            loadGames()
        }
    }

    private func loadGames() {
        guard let bottle = steamBottle else { return }
        isLoading = true
        loadError = nil
        Task {
            let scanned = await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    let games = SteamLibraryScanner.shared.scanGames(bottle: bottle)
                    continuation.resume(returning: games)
                }
            }
            await MainActor.run {
                games = scanned
                isLoading = false
            }
        }
    }

    private var emptyView: some View {
        ContentUnavailableView(
            "Steam Not Installed",
            systemImage: "gamecontroller",
            description: Text("Install Steam in a bottle to play Windows games.")
        )
        .overlay(alignment: .bottom) {
            Button {
                showSteamSetup = true
            } label: {
                Label("Install Steam", systemImage: "arrow.down.circle")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 40)
        }
    }

    private var installedView: some View {
        NavigationSplitView {
            List(selection: $selectedCategory) {
                ForEach(SteamCategory.allCases) { category in
                    Label(category.rawValue, systemImage: category.icon)
                        .tag(category)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if let bottle = steamBottle {
                        Button("Launch Steam") {
                            do {
                                try Wine.launchSteam(bottle: bottle)
                            } catch {
                                self.loadError = error.localizedDescription
                            }
                        }
                    }
                }
            }
        } content: {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Picker("View", selection: $viewMode) {
                        ForEach(ViewMode.allCases, id: \.self) { mode in
                            Image(systemName: mode == .grid ? "square.grid.2x2" : "list.bullet")
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                if isLoading {
                    loadingPlaceholder
                } else if filteredGames.isEmpty {
                    if games.isEmpty {
                        ContentUnavailableView(
                            "No Games Found",
                            systemImage: "tray",
                            description: Text("Your Steam library appears empty. Install games through Steam.")
                        )
                    } else {
                        ContentUnavailableView {
                            Text("No matching games")
                                .font(.headline)
                            Text("Try a different search term or category filter.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    if viewMode == .grid {
                        gridView
                    } else {
                        listView
                    }
                }
            }
        } detail: {
            if let game = selectedGame {
                GameDetailSheet(game: game, bottle: steamBottle)
            } else {
                ContentUnavailableView(
                    "Select a Game",
                    systemImage: "gamecontroller",
                    description: Text("Choose a game to view details and launch.")
                )
            }
        }
        .navigationTitle("Steam Library")
        .searchable(text: $searchText, placement: .toolbar, prompt: "Search games")
        .navigationSplitViewStyle(.balanced)
        .alert("Error", isPresented: .constant(loadError != nil)) {
            Button("OK") { loadError = nil }
        } message: {
            Text(loadError ?? "An error occurred")
        }
    }

    private var loadingPlaceholder: some View {
        ScrollView {
            VStack(spacing: 16) {
                ProgressView("Scanning Steam library...")
                    .controlSize(.large)
                Text("This may take a moment on first scan.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var filteredGames: [SteamGame] {
        let categoryFiltered: [SteamGame]
        switch selectedCategory {
        case .all:
            categoryFiltered = games
        case .dx11:
            categoryFiltered = games.filter { $0.apiType == .dx11 || $0.apiType == .dx10 || $0.apiType == .dx9 }
        case .dx12:
            categoryFiltered = games.filter { $0.apiType == .dx12 }
        }

        if searchText.isEmpty { return categoryFiltered }
        return categoryFiltered.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var gridView: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 180, maximum: 220), spacing: 16)],
                spacing: 16
            ) {
                ForEach(filteredGames) { game in
                    GameCardView(game: game, bottle: steamBottle)
                        .onTapGesture {
                            selectedGame = game
                        }
                }
            }
            .padding(20)
        }
    }

    private var listView: some View {
        List(filteredGames, selection: $selectedGame) { game in
            GameListRow(game: game)
                .tag(game)
        }
        .listStyle(.inset)
    }
}
