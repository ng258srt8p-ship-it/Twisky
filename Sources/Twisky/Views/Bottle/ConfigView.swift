import SwiftUI
import TwiskyKit

struct ConfigView: View {
    @EnvironmentObject var bottleVM: BottleVM
    @Environment(\.dismiss) var dismiss
    let bottle: Bottle
    @State private var settings: BottleSettings
    @State private var showSavePrompt = false
    @State private var hasChanges = false

    init(bottle: Bottle) {
        self.bottle = bottle
        _settings = State(initialValue: bottle.settings)
    }

    var body: some View {
        ScrollView {
            Form {
                Section("Wine") {
                    Picker("Windows Version", selection: $settings.windowsVersion) {
                        ForEach(WinVersion.allCases, id: \.self) { v in
                            Text(v.displayName).tag(v)
                        }
                    }
                    Toggle("Retina Mode", isOn: $settings.retinaMode)
                    Picker("Enhanced Sync", selection: $settings.syncMode) {
                        Text("None").tag(SyncMode.none)
                        Text("ESYNC").tag(SyncMode.esync)
                        Text("MSYNC").tag(SyncMode.msync)
                    }
                }

                Section("Graphics") {
                    Picker("Graphics Layer", selection: $settings.graphicsLayer) {
                        ForEach(GraphicsLayer.allCases, id: \.self) { l in
                            Text(l.displayName).tag(l)
                        }
                    }
                    Toggle("DXVK", isOn: $settings.dxvk)
                    Toggle("DXVK Async", isOn: $settings.dxvkAsync)
                    Toggle("Metal HUD", isOn: $settings.metalHud)
                    Toggle("MetalFX Upscaling", isOn: $settings.metalFX)
                    Toggle("AVX Emulation", isOn: $settings.avx)
                }

                steamSection
            }
            .formStyle(.grouped)
            .padding(20)
        }
        .navigationTitle("Config")
        .toolbar {
            ToolbarItemGroup {
                Button {
                    try? WhiskyWineInstaller.runWine(command: "winecfg", prefix: bottle.winePrefixPath.path)
                } label: {
                    Label("winecfg", systemImage: "terminal")
                }
                Button {
                    try? WhiskyWineInstaller.runWine(command: "regedit", prefix: bottle.winePrefixPath.path)
                } label: {
                    Label("Regedit", systemImage: "terminal")
                }
                Button {
                    try? WhiskyWineInstaller.runWine(command: "control", prefix: bottle.winePrefixPath.path)
                } label: {
                    Label("Control Panel", systemImage: "gear")
                }
                Spacer()
                if hasChanges {
                    Button("Save") {
                        saveSettings()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                } else {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .onChange(of: settings) { _, _ in
            hasChanges = settings != bottle.settings
        }
        .alert("Unsaved Changes", isPresented: $showSavePrompt) {
            Button("Discard") {
                dismiss()
            }
            Button("Save") {
                saveSettings()
            }
        } message: {
            Text("You have unsaved changes. Do you want to save them before closing?")
        }
    }

    private func saveSettings() {
        bottleVM.updateBottle(
            Bottle(
                id: bottle.id,
                name: bottle.name,
                settings: settings,
                programs: bottle.programs,
                dateCreated: bottle.dateCreated,
                dateModified: Date()
            )
        )
        hasChanges = false
    }

    @ViewBuilder
    private var steamSection: some View {
        Section {
            if SteamHelper.isSteamInstalled(bottle: bottle) {
                Label("Steam Compatibility Optimized", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Enable Steam Compatibility Layer") {
                    var updated = settings
                    SteamHelper.applySteamOptimization(to: &updated)
                    settings = updated
                    hasChanges = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
