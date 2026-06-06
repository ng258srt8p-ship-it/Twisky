import SwiftUI
import TwiskyKit

struct SettingsContentTab: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var selectedPane: SettingsPane? = .general

    enum SettingsPane: String, CaseIterable, Identifiable {
        case general = "General"
        case wine = "Wine"
        case logs = "Logs"
        case steam = "Steam"
        case about = "About"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .general: "gearshape"
            case .wine: "wineglass"
            case .logs: "doc.text"
            case .steam: "gamecontroller"
            case .about: "info.circle"
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedPane) {
                ForEach(SettingsPane.allCases) { pane in
                    Label(pane.rawValue, systemImage: pane.icon)
                        .tag(pane)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Settings")
        } detail: {
            switch selectedPane {
            case .general: GeneralSettingsView()
            case .wine: WineSettingsView()
            case .logs: LogsSettingsView()
            case .steam: SteamSettingsView(bottleVM: bottleVM)
            case .about: AboutSettingsView()
            case nil: ContentUnavailableView("Select a Setting", systemImage: "gearshape")
            }
        }
        .navigationSplitViewStyle(.balanced)
    }
}

struct GeneralSettingsView: View {
    @AppStorage("launchOnLogin") private var launchOnLogin = false
    @AppStorage("closeBottlesOnQuit") private var closeBottlesOnQuit = true
    @AppStorage("defaultViewMode") private var defaultViewMode = "grid"

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch Twisky at login", isOn: $launchOnLogin)
                Toggle("Terminate bottles when quitting", isOn: $closeBottlesOnQuit)
            }
            Section("Appearance") {
                Picker("Steam Library default view", selection: Binding(
                    get: { self.defaultViewMode },
                    set: { self.defaultViewMode = $0 }
                )) {
                    Text("Grid").tag("grid")
                    Text("List").tag("list")
                }
            }
            Section("Updates") {
                Toggle("Check for updates automatically", isOn: .constant(true))
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .navigationTitle("General")
    }
}

struct WineSettingsView: View {
    @AppStorage("wineProvider") private var wineProvider = "homebrew"
    @State private var wineInstalled = WhiskyWineInstaller.isWhiskyWineInstalled()
    @State private var gptkInfo: GPTKInfo? = nil
    @State private var gpuInfo: GPUDetector.GPUInfo? = nil

    var body: some View {
        Form {
            Section("Wine Installation") {
                Picker("Wine Provider", selection: Binding(
                    get: { self.wineProvider },
                    set: { self.wineProvider = $0 }
                )) {
                    Text("Homebrew (recommended)").tag("homebrew")
                    Text("Game Porting Toolkit").tag("gptk")
                    Text("Gcenx Build").tag("gcenx")
                }
                HStack {
                    Text("Status")
                    Spacer()
                    if wineInstalled {
                        Label("Wine installed", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("Not Installed", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
                if wineInstalled {
                    HStack {
                        Text("Path")
                        Spacer()
                        if let winePath = WhiskyWineInstaller.wineURL {
                            Text(winePath.lastPathComponent)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            Section("Game Porting Toolkit") {
                if let gptk = gptkInfo {
                    HStack {
                        Text("GPTK Version")
                        Spacer()
                        Text(gptk.version ?? "Unknown")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("D3DMetal")
                        Spacer()
                        Label(gptk.hasD3DMetal ? "Available" : "Not found", systemImage: gptk.hasD3DMetal ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(gptk.hasD3DMetal ? .green : .orange)
                    }
                    HStack {
                        Text("MetalFX Upscaling")
                        Spacer()
                        Label(gptk.hasMetalFX ? "Available" : "Not found", systemImage: gptk.hasMetalFX ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(gptk.hasMetalFX ? .green : .orange)
                    }
                } else {
                    HStack {
                        Text("GPTK Status")
                        Spacer()
                        Label("Not Detected", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                    Text("Install Game Porting Toolkit from Apple to enable D3DMetal graphics translation.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Hardware") {
                if let info = gpuInfo {
                    HStack {
                        Text("Chip")
                        Spacer()
                        Text(info.chipName)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Unified Memory")
                        Spacer()
                        Text("\(String(format: "%.0f", info.unifiedMemoryGB)) GB")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Metal GPU Family")
                        Spacer()
                        Text("Metal \(info.metalFamily)")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ProgressView("Detecting hardware...")
                        .controlSize(.small)
                }
            }
            Section("Advanced") {
                Toggle("Enable debug logging", isOn: .constant(false))
                Button("Open Log File") {
                    let url = URL(fileURLWithPath: FileLogSink.logFilePath)
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .navigationTitle("Wine")
        .task {
            gpuInfo = await GPUDetector.detect()
            gptkInfo = try? GPTKDetector.detect()
        }
    }
}

struct SteamSettingsView: View {
    @AppStorage("steamAutoLogin") private var steamAutoLogin = true
    @AppStorage("steamMetalFX") private var steamMetalFX = true
    @EnvironmentObject var bottleVM: BottleVM
    @State private var steamBottle: Bottle?
    @State private var gameCount = 0

    init(bottleVM: BottleVM) {
        self._steamBottle = State(initialValue: bottleVM.bottles.first { SteamHelper.isSteamInstalled(bottle: $0) })
    }

    var body: some View {
        Form {
            Section("Steam Integration") {
                Toggle("Auto-login to Steam", isOn: Binding(
                    get: { self.steamAutoLogin },
                    set: { self.steamAutoLogin = $0 }
                ))
                Toggle("Enable MetalFX upscaling for Steam games", isOn: Binding(
                    get: { self.steamMetalFX },
                    set: { self.steamMetalFX = $0 }
                ))
            }
            Section("Compatibility") {
                Toggle("Enable webhelper fix", isOn: .constant(true))
                Text("Required for Steam's UI to render correctly under Wine.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Disable Steam auto-updates", isOn: .constant(true))
            }
            Section("Library") {
                if let bottle = steamBottle {
                    HStack {
                        Text("Steam Bottle")
                        Spacer()
                        Text(bottle.name).foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Games Detected")
                        Spacer()
                        Text("\(gameCount)").foregroundStyle(.secondary)
                    }
                } else {
                    HStack {
                        Text("Status")
                        Spacer()
                        Label("Steam not installed in any bottle", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
                Button("Re-scan Steam Library") {
                    reScan()
                }
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .navigationTitle("Steam")
    }

    private func reScan() {
        guard let bottle = steamBottle else { return }
        gameCount = SteamLibraryScanner.shared.scanGames(bottle: bottle).count
    }
}

struct AboutSettingsView: View {
    @State private var gpuInfo: GPUDetector.GPUInfo? = nil
    @State private var gptkInfo: GPTKInfo? = nil

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "wineglass")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Twisky")
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("Version 0.1.0 (Build 1)")
                .font(.body)
                .foregroundStyle(.secondary)
            Text("Run Windows games on Apple Silicon Mac")
                .font(.subheadline)
            VStack(alignment: .leading, spacing: 4) {
                if let info = gpuInfo {
                    Text(info.description).font(.caption).foregroundStyle(.secondary)
                }
                if let gptk = gptkInfo {
                    Text(gptk.description).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
            Divider().frame(width: 200)
            HStack(spacing: 16) {
                Button("GitHub") {
                    if let url = URL(string: "https://github.com/anomalyco/Twisky") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            .font(.caption)
        }
        .padding(40)
        .navigationTitle("About")
        .task {
            gpuInfo = await GPUDetector.detect()
            gptkInfo = try? GPTKDetector.detect()
        }
    }
}

struct LogsSettingsView: View {
    @State private var logEntries: [LogEntry] = []
    @State private var showCopiedAlert = false
    @State private var filterLevel: LogEntry.Level? = nil

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Twisky Logs")
                    .font(.headline)
                Spacer()
                Menu("Filter") {
                    Button("All Levels") { filterLevel = nil }
                    Divider()
                    Button("Info+") { filterLevel = .info }
                    Button("Warning+") { filterLevel = .warning }
                    Button("Error only") { filterLevel = .error }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Button("Clear") {
                    logEntries.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Button("Copy") {
                    copyLogToClipboard()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Button("Reveal in Finder") {
                    let url = URL(fileURLWithPath: FileLogSink.logFilePath)
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal)

            if logEntries.isEmpty {
                ContentUnavailableView(
                    "No Logs",
                    systemImage: "doc.text.slash",
                    description: Text("Twisky has not generated any log entries yet.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let filteredEntries = filterLevel.map { entries.filter { $0.level >= filterLevel! } } ?? logEntries
                ScrollView {
                    Text(filteredEntries.map(\.formattedWithSource).joined(separator: "\n"))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(.quaternary.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal)
            }

            HStack {
                Text("Location: \(FileLogSink.logFilePath)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text("\(logEntries.count) entries")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
        }
        .navigationTitle("Logs")
        .task {
            await refreshLogs()
        }
        .task {
            // Auto-refresh every 2 seconds
            while true {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                await refreshLogs()
            }
        }
        .alert("Log Copied", isPresented: $showCopiedAlert) {
            Button("OK") {}
        }
    }

    private func refreshLogs() async {
        let entries = twiskyLogger.entries()
        let filtered = filterLevel.map { entries.filter { $0.level >= filterLevel! } } ?? entries
        await MainActor.run {
            logEntries = filtered
        }
    }

    private func copyLogToClipboard() {
        let text = logEntries.map(\.formattedWithSource).joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        showCopiedAlert = true
    }
}
