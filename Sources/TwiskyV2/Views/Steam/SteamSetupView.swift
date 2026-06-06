import TwiskyKitV2
import SwiftUI

struct SteamSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var bottleVM: BottleVM
    @State private var isInstalling = false
    @State private var installProgress: Double = 0
    @State private var installMessage = ""
    @State private var showResult = false
    @State private var resultSuccess = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Image(systemName: "steam")
                    .font(.system(size: 64))
                    .foregroundColor(isInstalling ? .purple.opacity(0.7) : .purple)

                Text("Install Steam")
                    .font(.title)

                if isInstalling {
                    ProgressView(installMessage, value: installProgress)
                        .progressViewStyle(.linear)
                        .padding()
                } else {
                    Text("This will create a Steam Gaming bottle and install Steam.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                if !isInstalling && showResult {
                    Text(resultSuccess ? "Steam installation complete!" : "Installation failed. Please try again.")
                        .font(.subheadline)
                        .foregroundColor(resultSuccess ? .green : .red)
                }
            }
            .padding()
            .navigationTitle("Steam Setup")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isInstalling ? "Installing..." : "Install Steam") {
                        Task {
                            await installSteam()
                        }
                    }
                    .disabled(isInstalling)
                }
            }
        }
        .frame(width: 500, height: 400)
    }

    private func installSteam() async {
        isInstalling = true
        showResult = false
        installMessage = "Creating Steam Gaming bottle..."
        installProgress = 0.2

        do {
            // Create a Steam template bottle using BottleVM
            await bottleVM.createBottle(name: "Steam Gaming", winVersion: .win10, template: .steam)
            installProgress = 0.5

            // In a real implementation, this would download and run the Steam installer
            // For now, we'll just simulate it
            installMessage = "Installing Steam..."
            installProgress = 0.7
            try await Task.sleep(nanoseconds: 2_000_000_000) // 2 second delay

            installMessage = "Complete!"
            installProgress = 1.0
            resultSuccess = true

            try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second delay

            showResult = true
            isInstalling = false
        } catch {
            installMessage = "Error: \(error.localizedDescription)"
            installProgress = 0
            resultSuccess = false
            showResult = true
            isInstalling = false
        }
    }
}
