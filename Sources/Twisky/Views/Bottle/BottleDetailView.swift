import SwiftUI
import UniformTypeIdentifiers
import TwiskyKit
import os.log

struct BottleDetailView: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var path = NavigationPath()
    @State private var showFilePicker = false
    @State private var showInstallSuccess = false
    @State private var lastInstalledName = ""
    @State private var isDragTargeted = false

    private var escapedBottleName: String {
        bottle.name.replacingOccurrences(of: "'", with: "'\\''")
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    pinnedProgramsSection
                    quickActionsSection
                }
                .padding(20)
            }
            .background(.background)
            .navigationTitle(bottle.name)
            .navigationDestination(for: BottleNavDestination.self) { destination in
                switch destination {
                case .config: ConfigView(bottle: bottle)
                case .programs: ProgramsView(bottle: bottle)
                case .winetricks: WinetricksView(bottle: bottle)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        try? runWine()
                    } label: {
                        Image(systemName: "terminal")
                            .accessibilityLabel("Run Winecfg")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        showFilePicker = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("Install program")
                    }
                }
            }
            .bottomBar {
                BottomBar(bottle: bottle)
            }
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.exe],
            allowsMultipleSelection: true
        ) { result in
            guard case .success(let urls) = result else { return }
            for url in urls {
                installProgram(from: url)
            }
        }
        .alert("Installed \(lastInstalledName)", isPresented: $showInstallSuccess) {
            Button("OK") {}
        }
    }

    private func installProgram(from url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        let destURL = bottle.driveCProgramsPath.appendingPathComponent(url.lastPathComponent)

        do {
            try FileManager.default.createDirectory(
                at: destURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try FileManager.default.copyItem(at: url, to: destURL)
        } catch {
            twiskyLogger.error("Failed to install program: \(error)")
            return
        }

        let program = Program(
            name: url.deletingPathExtension().lastPathComponent,
            path: destURL.path,
            isGame: true
        )
        bottleVM.addProgram(program, to: bottle)
        lastInstalledName = program.name
        showInstallSuccess = true
    }

    private func runWine(_ command: String = "winecfg") throws {
        try WhiskyWineInstaller.runWine(command: command, prefix: bottle.winePrefixPath.path)
    }

    private func openTerminal() {
        let script = """
        tell application "Terminal"
            activate
            do script "export WINEPREFIX='\(escapedBottleName)'; export WINEMSYNC=1; export WINEESYNC=1"
        end tell
        """
        var error: NSDictionary?
        NSAppleScript(source: script)?.executeAndReturnError(&error)
    }

    private func openCDrive() {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: bottle.winePrefixPath.appendingPathComponent("drive_c").path)
    }

    private var headerSection: some View {
        HStack(spacing: 20) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.tint.opacity(0.1))
                    .frame(width: 72, height: 72)
                Image(systemName: "wineglass")
                    .font(.largeTitle)
                    .foregroundStyle(.tint)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(bottle.name)
                    .font(.title)
                    .fontWeight(.bold)
                HStack(spacing: 8) {
                    BadgeView(text: bottle.settings.windowsVersion.displayName)
                    if bottle.settings.dxvk {
                        BadgeView(text: "DXVK")
                    }
                    BadgeView(text: bottle.settings.graphicsLayer.displayName)
                }
                Text("\(bottle.programs.count) installed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var pinnedProgramsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Programs")
                .font(.headline)
            if bottle.programs.isEmpty {
                ContentUnavailableView(
                    "No Programs Installed",
                    systemImage: "square.and.arrow.down",
                    description: Text("Drag and drop a .exe file to install, or click the plus button.")
                )
                .padding(.vertical, 32)
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isDragTargeted ? Color.accentColor : Color.clear, lineWidth: 2)
                }
                .background(isDragTargeted ? Color.accentColor.opacity(0.06) : Color.clear)
                .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                    handleDrop(providers)
                }
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 90, maximum: 110), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(bottle.programs) { program in
                        ProgramCard(program: program, bottle: bottle)
                    }
                }
                .padding(.vertical, 4)
                .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                    handleDrop(providers)
                }
            }
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      url.pathExtension.lowercased() == "exe" || url.pathExtension.lowercased() == "msi" else { return }
                Task { @MainActor in
                    installProgram(from: url)
                }
            }
        }
        return true
    }

    private var quickActionsSection: some View {
        Form {
            Section("Quick Actions") {
                NavigationLink(value: BottleNavDestination.config) {
                    Label("Configure", systemImage: "gearshape")
                }
                NavigationLink(value: BottleNavDestination.programs) {
                    Label("Manage Programs", systemImage: "list.bullet")
                }
                NavigationLink(value: BottleNavDestination.winetricks) {
                    Label("Winetricks", systemImage: "wrench")
                }
                Button {
                    openTerminal()
                } label: {
                    Label("Open Terminal", systemImage: "terminal")
                }
                .buttonStyle(.plain)
                Button {
                    openCDrive()
                } label: {
                    Label("Open C: Drive", systemImage: "folder")
                }
                .buttonStyle(.plain)
            }
        }
        .formStyle(.grouped)
    }
}

enum BottleNavDestination: Hashable {
    case config, programs, winetricks
}

struct BadgeView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(.tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.tint.opacity(0.12))
            .clipShape(.capsule)
    }
}

struct ProgramCard: View {
    let program: Program
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var isHovering = false
    @State private var showCopiedToast = false
    @State private var showError = false
    @State private var executionError: LocalizedError?

    var body: some View {
        VStack(spacing: 6) {
            Button {
                runProgram()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.quaternary.opacity(0.4))
                        .aspectRatio(1, contentMode: .fit)
                    Image(systemName: "app")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "play.fill")
                        .font(.caption2)
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(.tint)
                        .clipShape(.circle)
                        .offset(x: -4, y: -4)
                        .opacity(isHovering ? 1 : 0)
                }
            }
            .buttonStyle(.plain)
            .contentShape(.rect)

            Text(program.name)
                .font(.caption)
                .lineLimit(1)
        }
        .frame(width: 90)
        .contentShape(.rect)
        .scaleEffect(isHovering ? 1.05 : 1.0)
        .animation(.interactiveSpring(response: 0.3), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
        .alert("Could Not Launch \(program.name)", isPresented: $showError) {
            Button("OK") {}
        } message: {
            if let executionError {
                Text(executionError.localizedDescription)
            }
        }
        .contextMenu {
            Button("Run") {
                runProgram()
            }
            Button("Show in Finder") {
                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: URL(fileURLWithPath: program.path).deletingLastPathComponent().path)
            }
            Button("Copy Path") {
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(program.path, forType: .string)
            }
            Divider()
            Button("Delete", role: .destructive) {
                bottleVM.removeProgram(program, from: bottle)
            }
        }
    }

    private func runProgram() {
        do {
            try Wine.runProgram(program, bottle: bottle)
            bottleVM.recordLaunch(of: program, in: bottle)
        } catch let error as LocalizedError {
            executionError = error
            showError = true
        } catch {
            executionError = ExecutionError(message: error.localizedDescription)
            showError = true
        }
    }
}

private struct ExecutionError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
