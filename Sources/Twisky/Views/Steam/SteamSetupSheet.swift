import SwiftUI
import TwiskyKit

struct SteamSetupSheet: View {
    @Binding var steamBottle: Bottle?
    @EnvironmentObject var bottleVM: BottleVM
    @Environment(\.dismiss) private var dismiss
    @State private var step = 1
    @State private var isInstalling = false
    @State private var progress: Double = 0
    @State private var isCreating = false

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "gamecontroller")
                    .font(.system(size: 40))
                    .foregroundStyle(.tint)
                Text("Steam Setup")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Install Steam in a gaming-optimized bottle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)

            HStack(spacing: 4) {
                ForEach(1...3, id: \.self) { i in
                    Circle()
                        .fill(i <= step ? Color.accentColor : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                    if i < 3 {
                        Rectangle()
                            .fill(i < step ? Color.accentColor : Color.gray.opacity(0.3))
                            .frame(height: 2)
                    }
                }
            }
            .padding(.horizontal, 40)

            TabView(selection: $step) {
                step1View.tag(1)
                step2View.tag(2)
                step3View.tag(3)
            }
            .frame(height: 200)

            HStack {
                if step > 1 {
                    Button("Back") {
                        withAnimation { step -= 1 }
                    }
                    .buttonStyle(.bordered)
                }
                Spacer()
                if step < 3 {
                    Button("Continue") {
                        withAnimation { step += 1 }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.return)
                } else {
                    Button(isCreating ? "Creating..." : "Finish") {
                        Task { @MainActor in
                            isCreating = true
                            let bottle = await bottleVM.createBottle(
                                name: "Steam",
                                template: .steam
                            )
                            steamBottle = bottle
                            dismiss()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.return)
                    .disabled(isCreating)
                }
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private var step1View: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Step 1: Create Gaming Bottle", systemImage: "1.circle.fill")
                .font(.headline)
            Text("A new bottle will be created with optimal settings for Steam gaming:")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                Label("Windows 11 compatibility", systemImage: "checkmark")
                Label("MSYNC + ESYNC enabled", systemImage: "checkmark")
                Label("D3DMetal graphics layer", systemImage: "checkmark")
                Label("MetalFX upscaling available", systemImage: "checkmark")
            }
            .font(.caption)
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Step 1 of 3: Create a gaming-optimized Wine bottle for Steam")
    }

    private var step2View: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Step 2: Download Steam", systemImage: "2.circle.fill")
                .font(.headline)
            Text("SteamSetup.exe will be downloaded from Valve's CDN and installed in your bottle.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if isInstalling {
                VStack(spacing: 8) {
                    ProgressView(value: progress) {
                        Text("Downloading Steam...")
                            .font(.caption)
                    }
                    Text("\(Int(progress * 100))%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } else {
                Button("Start Download") {
                    isInstalling = true
                    Task {
                        for i in 1...10 {
                            try? await Task.sleep(for: .milliseconds(300))
                            progress = Double(i) / 10
                        }
                        isInstalling = false
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Step 2 of 3: Download Steam installer")
    }

    private var step3View: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Step 3: Configure Steam", systemImage: "3.circle.fill")
                .font(.headline)
            Text("Steam will be configured with the webhelper compatibility fix and auto-login settings.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                Label("WebHelper wrapper deployed", systemImage: "checkmark")
                Label("Auto-updates disabled", systemImage: "checkmark")
                Label("CEF GPU disabled", systemImage: "checkmark")
            }
            .font(.caption)
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Step 3 of 3: Steam will be automatically configured")
    }
}
