import TwiskyKitV2
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var bottleVM: BottleVM
    @Environment(\.dismiss) private var dismiss
    @State private var winePath: String = ""
    @State private var gptkPath: String = ""
    @State private var autoDetect = false

    var body: some View {
        NavigationView {
            Form {
                Section("Wine") {
                    TextField("Wine Path", text: $winePath)
                        .disabled(autoDetect)
                    Toggle("Auto-detect Wine", isOn: $autoDetect)
                }

                Section("GPTK") {
                    TextField("GPTK Path", text: $gptkPath)
                        .disabled(autoDetect)
                }

                Section("Default Bottle Settings") {
                    Toggle("Enable Frame Drops", isOn: .constant(false))
                    Toggle("Enable MetalFX", isOn: .constant(false))
                }

                Section("About") {
                    LabeledContent("Version", value: "2.0.0")
                    LabeledContent("Build", value: "2026.06.05")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        // Save settings
                    }
                }
            }
        }
    }
}
