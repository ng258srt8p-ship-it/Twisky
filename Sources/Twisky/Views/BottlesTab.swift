import SwiftUI
import TwiskyKit

struct BottlesTab: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var selectedBottle: Bottle?
    @State private var searchText = ""
    @State private var showNewBottle = false

    var filteredBottles: [Bottle] {
        if searchText.isEmpty {
            return bottleVM.bottles
        }
        return bottleVM.bottles.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedBottle) {
                ForEach(filteredBottles) { bottle in
                    BottleRow(bottle: bottle)
                        .tag(bottle)
                }
            }
            .listStyle(.sidebar)
            .searchable(text: $searchText, placement: .sidebar, prompt: "Search bottles")
            .navigationTitle("Bottles")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showNewBottle = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("New Bottle")
                    }
                }
            }
            .sheet(isPresented: $showNewBottle) {
                BottleCreationView()
            }
        } detail: {
            if let bottle = selectedBottle {
                BottleDetailView(bottle: bottle)
            } else {
                ContentUnavailableView(
                    "Select a Bottle",
                    systemImage: "wineglass",
                    description: Text("Choose a bottle from the sidebar to view its details and programs.")
                )
            }
        }
        .navigationSplitViewStyle(.balanced)
    }
}

struct BottleRow: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    // @State is safe here because Bottle is a reference type (class).
    // SwiftUI preserves state by view identity; since Bottle instances
    // are stable references, alert/sheet state remains bound to the
    // correct bottle even after list reuse.
    @State private var showDeleteConfirm = false
    @State private var showRename = false
    @State private var renameText = ""

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wineglass")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(bottle.name)
                    .font(.body)
                    .lineLimit(1)
                Text(bottle.settings.windowsVersion.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button("Open Winecfg") {
                try? WhiskyWineInstaller.runWine(command: "winecfg", prefix: bottle.winePrefixPath.path)
            }
            Button("Rename...") {
                renameText = bottle.name
                showRename = true
            }
            Divider()
            Button("Delete", role: .destructive) {
                showDeleteConfirm = true
            }
        }
        .alert("Delete Bottle", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                bottleVM.deleteBottle(bottle)
            }
        } message: {
            Text("Delete \(bottle.name) and all its programs?")
        }
        .sheet(isPresented: $showRename) {
            RenameSheet(currentName: bottle.name, name: $renameText) { newName in
                bottleVM.renameBottle(bottle, to: newName)
            }
        }
    }
}
