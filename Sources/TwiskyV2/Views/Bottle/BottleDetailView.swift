import TwiskyKitV2
import SwiftUI

struct BottleDetailView: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var showSettings = false
    @State private var showPrograms = false
    @State private var showSteam = false
    @State private var isRunningProgram = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                BottleHeader(bottle: bottle)
                BottleInfoSection(bottle: bottle)
                QuickActionsSection(bottle: bottle, isRunning: $isRunningProgram)
                if bottleVM.steamGames.isEmpty {
                    SteamSection()
                } else {
                    SteamGamesSection()
                }
            }
            .padding()
        }
        .navigationTitle(bottle.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            BottleSettingsView(bottle: bottle)
        }
        .sheet(isPresented: $showPrograms) {
            ProgramsView()
        }
        .sheet(isPresented: $showSteam) {
            SteamSetupView()
        }
        .task {
            bottleVM.refreshSteam()
        }
    }
}

struct BottleHeader: View {
    let bottle: Bottle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(bottle.name)
                        .font(.title)
                        .fontWeight(.bold)
                    Text(bottle.winVersion.displayName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
                if bottle.isInitialized {
                    Label("Initialized", systemImage: "checkmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .foregroundColor(.green)
                } else {
                    Label("Not Initialized", systemImage: "exclamationmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .foregroundColor(.orange)
                }
            }
            Divider()
            HStack(spacing: 16) {
                Label(bottle.directoryName, systemImage: "folder")
                    .font(.caption)
                    .foregroundColor(.secondary)
                if let lastUsed = bottle.lastUsed {
                    Label(lastUsed.formatted(date: .abbreviated, time: .omitted), systemImage: "clock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct BottleInfoSection: View {
    let bottle: Bottle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Information")
                .font(.headline)
            InfoRow(icon: "calendar", label: "Created", value: bottle.createdAt.formatted(date: .abbreviated, time: .omitted))
            InfoRow(icon: "calendar.badge.clock", label: "Updated", value: bottle.updatedAt.formatted(date: .abbreviated, time: .omitted))
            if let lastUsed = bottle.lastUsed {
                InfoRow(icon: "clock", label: "Last Used", value: lastUsed.formatted(date: .abbreviated, time: .shortened))
            }
            InfoRow(icon: "folder", label: "Path", value: bottle.directoryName)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }
}

struct QuickActionsSection: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @Binding var isRunning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
            HStack(spacing: 12) {
                ActionButton(
                    icon: "play.circle",
                    label: "Run Program",
                    color: .blue,
                    action: {
                        isRunning = true
                        Task {
                            await bottleVM.runProgram(placeholderProgram())
                        }
                    },
                    disabled: isRunning
                )
                ActionButton(
                    icon: "gearshape",
                    label: "Settings",
                    color: .gray,
                    action: { /* handled by parent */ }
                )
                ActionButton(
                    icon: "gamecontroller",
                    label: "Steam",
                    color: .purple,
                    action: { /* handled by parent */ }
                )
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }

    private func placeholderProgram() -> Program {
        Program(
            id: UUID(),
            name: "placeholder",
            executablePath: "C:\\placeholder.exe",
            arguments: "",
            workingDirectory: nil,
            icon: nil,
            lastRun: nil,
            runCount: 0,
            createdAt: Date()
        )
    }
}

struct ActionButton: View {
    let icon: String
    let label: String
    let color: Color
    var action: () -> Void = {}
    var disabled: Bool = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title2)
                Text(label)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.1))
            .foregroundColor(color)
            .cornerRadius(10)
        }
        .disabled(disabled)
    }
}

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .foregroundColor(.primary)
                .lineLimit(1)
        }
    }
}

struct SteamSection: View {
    @EnvironmentObject var bottleVM: BottleVM

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "steam")
                .font(.title)
                .foregroundColor(.secondary)
            Text("No Steam Games Found")
                .font(.headline)
            Text("Install Steam in this bottle to scan for games.")
                .font(.caption)
                .foregroundColor(.secondary)
            Button("Scan Steam") {
                bottleVM.refreshSteam()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }
}

struct SteamGamesSection: View {
    @EnvironmentObject var bottleVM: BottleVM

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Steam Games")
                    .font(.headline)
                Spacer()
                Text("\(bottleVM.steamGames.count) games")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            if bottleVM.steamGames.isEmpty {
                Text("No games found.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(bottleVM.steamGames.prefix(12)) { game in
                        SteamGameCard(game: game)
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }
}

struct SteamGameCard: View {
    let game: SteamGame

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "gamecontroller")
                .font(.title2)
                .foregroundColor(.purple)
            Text(game.name)
                .font(.caption)
                .lineLimit(2)
            if let lastPlayed = game.lastPlayed {
                Text("Played \(lastPlayed, style: .date)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            if let apiType = game.apiType {
                Text(apiType.rawValue.uppercased())
                    .font(.caption2)
                    .foregroundColor(.purple)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }
}
