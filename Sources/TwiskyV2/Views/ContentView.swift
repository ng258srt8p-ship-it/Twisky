import TwiskyKitV2
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var selectedBottleId: String?
    @State private var showSettings = false

    var body: some View {
        NavigationSplitView {
            BottlesList()
                .navigationSplitViewColumnWidth(min: 260, ideal: 290)
                .toolbar {
                    ToolbarItem(placement: .secondaryAction) {
                        Button(action: { showSettings = true }) {
                            Image(systemName: "gearshape")
                        }
                        .help("Settings")
                    }
                }
                .alert("Error", isPresented: $bottleVM.showError) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(bottleVM.error?.errorDescription ?? "An unknown error occurred.")
                }
        } detail: {
            if let selectedId = selectedBottleId,
               let bottle = bottleVM.bottles.first(where: { $0.id.uuidString == selectedId }) {
                BottleDetailView(bottle: bottle)
            } else {
                EmptyStateView()
            }
        }
        .sheet(isPresented: $bottleVM.showCreateSheet) {
            BottleCreationView()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onAppear {
            Task {
                await bottleVM.loadBottles()
            }
        }
        .onChange(of: bottleVM.selectedBottle?.id.uuidString) { oldValue, newValue in
            selectedBottleId = newValue
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "cube.box")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            Text("Select a Bottle")
                .font(.title2)
            Text("Choose a bottle from the sidebar or create a new one.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct BottlesList: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var searchText = ""

    var filteredBottles: [Bottle] {
        if searchText.isEmpty {
            return bottleVM.bottles
        }
        return bottleVM.bottles.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List(selection: $bottleVM.selectedBottleId) {
            Section("Bottles") {
                if filteredBottles.isEmpty {
                    Text(searchText.isEmpty ? "No bottles yet" : "No matches")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(filteredBottles) { bottle in
                        BottleRow(bottle: bottle)
                            .tag(bottle.id.uuidString as String?)
                    }
                    .onDelete(perform: deleteBottles)
                }
            }
        }
        .listStyle(.sidebar)
        .searchable(text: $searchText, prompt: "Search bottles")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { bottleVM.showCreateSheet = true }) {
                    Image(systemName: "plus")
                }
                .help("New Bottle")
                .disabled(bottleVM.isCreatingBottle)
            }
        }
    }

    private func deleteBottles(at offsets: IndexSet) {
        Task {
            for index in offsets {
                if index < filteredBottles.count {
                    await bottleVM.deleteBottle(filteredBottles[index].id.uuidString)
                }
            }
        }
    }
}

struct BottleRow: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: bottle.icon ?? "cube.box")
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(bottle.name)
                        .font(.body)
                        .lineLimit(1)
                    if !bottle.isInitialized {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                HStack(spacing: 4) {
                    Text(bottle.winVersion.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if let lastUsed = bottle.lastUsed {
                        Text("·")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(lastUsed, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
