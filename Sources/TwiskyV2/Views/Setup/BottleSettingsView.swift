import TwiskyKitV2
import SwiftUI

struct BottleSettingsView: View {
    let bottle: Bottle
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var bottleVM: BottleVM
    @State private var settings: BottleSettings
    @State private var resolutionWidth: Double
    @State private var resolutionHeight: Double
    @State private var showSaveConfirmation = false

    init(bottle: Bottle) {
        self.bottle = bottle
        self._settings = State(initialValue: bottle.settings)
        self._resolutionWidth = State(initialValue: bottle.settings.graphics.resolutionWidth)
        self._resolutionHeight = State(initialValue: bottle.settings.graphics.resolutionHeight)
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Graphics") {
                    Picker("Graphics Layer", selection: $settings.graphics.graphicsLayer) {
                        ForEach(GraphicsLayer.allCases, id: \.self) { layer in
                            Text(layer.displayName).tag(layer)
                        }
                    }
                    VStack(alignment: .leading) {
                        Text("Resolution")
                        HStack {
                            TextField("Width", value: $resolutionWidth, format: .number)
                                .frame(width: 80)
                            Text("x")
                            TextField("Height", value: $resolutionHeight, format: .number)
                                .frame(width: 80)
                        }
                    }
                    Toggle("Frame Drops", isOn: $settings.graphics.frameDropsEnabled)
                    Toggle("MetalFX", isOn: $settings.graphics.metalFXEnabled)
                }

                Section("Wine") {
                    Picker("Sync Mode", selection: $settings.wine.syncMode) {
                        ForEach(SyncMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    TextField("Audio Backend", text: $settings.wine.audioBackend)
                }

                Section("Performance") {
                    TextField("CPU Count (0 = auto)", value: $settings.performance.cpuCount, format: .number)
                        .textFieldStyle(.roundedBorder)
                    TextField("Memory MB (0 = auto)", value: $settings.performance.memoryMB, format: .number)
                        .textFieldStyle(.roundedBorder)
                }
            }
            .onChange(of: resolutionWidth) { oldValue, newValue in
                settings.graphics.resolutionWidth = newValue
            }
            .onChange(of: resolutionHeight) { oldValue, newValue in
                settings.graphics.resolutionHeight = newValue
            }
            .navigationTitle("Bottle Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        bottleVM.updateBottleSettings(settings)
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 500, height: 500)
    }
}
