import TwiskyKitV2
import SwiftUI

/// Welcome/setup view shown when no bottles exist.
struct SetupView: View {
    @EnvironmentObject var bottleVM: BottleVM
    @State private var showCreateSheet = false

    @State private var gpuInfo: GPUInfo?
    @State private var gptkVersion: GPTKDetector.GPTKVersion?
    @State private var wineVersion: String?
    @State private var rosettaInstalled: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Welcome header
                VStack(spacing: 12) {
                    Image(systemName: "cube.box")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    Text("Welcome to Twisky v2")
                        .font(.title)
                    Text("Create your first Wine bottle to get started.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 32)

                // System info
                if let gpu = gpuInfo {
                    SystemInfoCard(title: "GPU", value: gpu.description, icon: "cpu")
                }

                if let gptk = gptkVersion {
                    SystemInfoCard(title: "GPTK", value: gptk.name, icon: "bolt.circle")
                }

                if let wine = wineVersion {
                    SystemInfoCard(title: "Wine", value: wine, icon: "terminal")
                }

                if !rosettaInstalled {
                    SystemInfoCard(title: "Rosetta 2", value: "Not installed", icon: "exclamationmark.triangle", isError: true)
                }

                // Create bottle button
                Button("Create First Bottle") {
                    showCreateSheet = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 40)
                .padding(.vertical, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            Task {
                await loadSystemInfo()
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            BottleCreationView()
        }
    }

    private func loadSystemInfo() async {
        do {
            gpuInfo = try await GPUDetector().detect()
        } catch {
            // Ignore GPU detection errors
        }

        gptkVersion = GPTKDetector.detect()

        do {
            wineVersion = try await WineInstaller().getWineVersion()
        } catch {
            // Wine is optional
        }

        do {
            rosettaInstalled = try await Rosetta2().isInstalled()
        } catch {
            rosettaInstalled = false
        }
    }
}

struct SystemInfoCard: View {
    let title: String
    let value: String
    let icon: String
    var isError: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isError ? .red : .blue)
                .frame(width: 24)
            Text(title)
                .font(.headline)
            Spacer()
            Text(value)
                .font(.body)
                .foregroundColor(isError ? .red : .primary)
        }
        .padding()
        .background(isError ? Color.red.opacity(0.1) : Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
    }
}
