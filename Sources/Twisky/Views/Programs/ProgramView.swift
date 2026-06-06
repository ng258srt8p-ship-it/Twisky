import SwiftUI
import TwiskyKit

struct ProgramView: View {
    let program: Program
    let bottle: Bottle
    @EnvironmentObject var bottleVM: BottleVM
    @State private var settings: ProgramSettings
    @State private var showError = false
    @State private var executionError: LocalizedError?

    init(program: Program, bottle: Bottle) {
        self.program = program
        self.bottle = bottle
        _settings = State(initialValue: program.settings ?? ProgramSettings())
    }

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.quaternary.opacity(0.4))
                    .frame(width: 80, height: 80)
                if let icon = program.icon() {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 40, height: 40)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                }
            }

            Text(program.name)
                .font(.title)
                .fontWeight(.bold)

            Form {
                Section("Launch Settings") {
                    Picker("Graphics Layer", selection: $settings.graphicsLayer) {
                        ForEach(GraphicsLayer.allCases, id: \.self) { layer in
                            Text(layer.displayName).tag(layer)
                        }
                    }
                    Toggle("MetalFX Upscaling", isOn: $settings.metalFX)
                }
                Section("Arguments") {
                    TextField("Command line arguments", text: $settings.launchArgs)
                    TextField("Environment variables (KEY=value per line)", text: Binding(
                        get: { settings.envVars.map { "\($0.key)=\($0.value)" }.joined(separator: "\n") },
                        set: {
                            settings.envVars = Dictionary(
                                uniqueKeysWithValues: $0.components(separatedBy: "\n")
                                    .filter { !$0.isEmpty }
                                    .compactMap { line in
                                        let parts = line.split(separator: "=", maxSplits: 1)
                                        guard parts.count == 2 else { return nil }
                                        return (String(parts[0]), String(parts[1]))
                                    }
                            )
                        }
                    ))
                }
                Section("Program Info") {
                    Text(program.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                    if let steamAppID = program.steamAppID {
                        Text("Steam App ID: \(steamAppID)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let lastLaunched = program.lastLaunched {
                        Text("Last launched: \(lastLaunched, style: .date)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            HStack(spacing: 12) {
                Button {
                    runProgram()
                } label: {
                    Label("Run", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)

                Button {
                    saveSettings()
                } label: {
                    Label("Save", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)
        }
        .padding(20)
        .navigationTitle(program.name)
        .alert("Could Not Launch \(program.name)", isPresented: $showError) {
            Button("OK") {}
        } message: {
            if let executionError {
                Text(executionError.localizedDescription)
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

    private func saveSettings() {
        var updatedProgram = program
        updatedProgram.settings = settings
        bottleVM.addProgram(updatedProgram, to: bottle)
    }
}

private struct ExecutionError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
