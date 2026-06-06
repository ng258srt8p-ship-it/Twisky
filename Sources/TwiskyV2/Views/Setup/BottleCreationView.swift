import TwiskyKitV2
import SwiftUI

struct BottleCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var bottleVM: BottleVM
    @State private var name = ""
    @State private var winVersion: Bottle.WinVersion = .win10
    @State private var template: Bottle.Template = .standard
    @State private var isCreating = false

    var body: some View {
        NavigationView {
            Form {
                Section("Bottle Details") {
                    TextField("Bottle Name", text: $name)
                        .autocorrectionDisabled()
                    Picker("Windows Version", selection: $winVersion) {
                        ForEach(Bottle.WinVersion.allCases, id: \.self) { version in
                            Text(version.displayName).tag(version)
                        }
                    }
                    Picker("Template", selection: $template) {
                        Text("Standard").tag(Bottle.Template.standard)
                        Text("Gaming").tag(Bottle.Template.gaming)
                        Text("Steam").tag(Bottle.Template.steam)
                    }
                    .pickerStyle(.radioGroup)
                }

                Section("Template Settings") {
                    switch template {
                    case .standard:
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Standard template with default settings.")
                            Text("Best for general-purpose use.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    case .gaming:
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Gaming template with D3DMetal and 1080p resolution.")
                            Text("Optimized for Windows games.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    case .steam:
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Steam template with D3DMetal, MetalFX, and 1080p resolution.")
                            Text("Includes Steam gaming configuration.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Create Bottle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            isCreating = true
                            await bottleVM.createBottle(name: name, winVersion: winVersion, template: template)
                            isCreating = false
                            dismiss()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
                    .contentShape(Rectangle())
                }
            }
        }
        .frame(width: 500, height: 400)
    }
}
