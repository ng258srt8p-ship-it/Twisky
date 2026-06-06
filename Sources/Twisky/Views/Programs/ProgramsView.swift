import SwiftUI
import UniformTypeIdentifiers
import TwiskyKit
import os.log

struct ProgramsView: View {
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var selectedProgram: Program.ID?
    @State private var searchText = ""
    @State private var showFilePicker = false
    @State private var isDragTargeted = false
    @State private var showUnsupportedAlert = false

    var filteredPrograms: [Program] {
        if searchText.isEmpty { return bottle.programs }
        return bottle.programs.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        Group {
            if bottle.programs.isEmpty {
                ContentUnavailableView(
                    "No Programs",
                    systemImage: "square.and.arrow.down",
                    description: Text("Drag and drop a .exe to install.")
                )
                .padding(.vertical, 32)
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isDragTargeted ? Color.accentColor : Color.clear, lineWidth: 2)
                }
                .background(isDragTargeted ? Color.accentColor.opacity(0.06) : Color.clear)
            } else {
                List(selection: $selectedProgram) {
                    ForEach(filteredPrograms) { program in
                        ProgramRow(program: program, bottle: bottle)
                            .tag(program.id)
                    }
                    .onDelete { deletePrograms($0) }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
                .searchable(text: $searchText, prompt: "Search programs")
            }
        }
        .navigationTitle("Programs")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showFilePicker = true
                } label: {
                    Image(systemName: "plus")
                        .accessibilityLabel("Install program")
                }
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
        .onDrop(of: [.fileURL], isTargeted: $isDragTargeted) { providers in
            handleDrop(providers)
        }
        .alert("Unsupported File", isPresented: $showUnsupportedAlert) {
            Button("OK") {}
        } message: {
            Text("Only .exe files can be installed into Wine bottles.")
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
            isGame: false
        )
        bottleVM.addProgram(program, to: bottle)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                let ext = url.pathExtension.lowercased()
                guard ext == "exe" else {
                    Task { @MainActor in
                        showUnsupportedAlert = true
                    }
                    return
                }
                Task { @MainActor in
                    installProgram(from: url)
                }
            }
        }
        return !providers.isEmpty
    }

    private func deletePrograms(_ indexSet: IndexSet) {
        let toRemove = indexSet.map { filteredPrograms[$0] }
        for program in toRemove {
            bottleVM.removeProgram(program, from: bottle)
        }
    }
}

struct ProgramRow: View {
    let program: Program
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var showError = false
    @State private var executionError: LocalizedError?

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary.opacity(0.4))
                    .frame(width: 36, height: 36)
                Image(systemName: "app")
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(program.name)
                    .font(.body)
                if program.isGame {
                    Text("Game")
                        .font(.caption)
                        .foregroundStyle(.tint)
                }
            }

            Spacer()

            if let lastLaunched = program.lastLaunched {
                Text(lastLaunched, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                runProgram()
            } label: {
                Image(systemName: "play.fill")
                    .accessibilityLabel("Run \(program.name)")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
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
