import SwiftUI
import TwiskyKit

struct SetupView: View {
    @Binding var showSetup: Bool
    @State private var step = 0
    @State private var setupComplete = false
    @State private var gpuInfo: GPUDetector.GPUInfo? = nil
    @State private var gptkInfo: GPTKInfo? = nil
    @State private var hasRunDetection = false
    @State private var isInstalling = false
    @State private var installProgress = 0.0
    @State private var installMessage = ""
    @State private var installPhase: WhiskyWineInstaller.InstallPhase = .preparing
    @State private var wineVerification: WhiskyWineInstaller.WineVerification? = nil
    @State private var wineCheckComplete = false
    @State private var showSkipConfirmation = false
    @State private var createdBottle: Bottle?
    @State private var isCreatingBottle = false
    @State private var showAdvanced = false
    @State private var customName = "Default"
    @State private var customWindowsVersion: WinVersion = .win11
    @State private var customSyncMode: SyncMode = .msync
    @State private var customGraphicsLayer: GraphicsLayer = .auto
    @State private var customMetalFX = true
    @State private var customAVX = false
    @State private var isSteamTemplate = false

    var isWineReady: Bool {
        wineVerification?.status == .ready
    }

    var canProceedToBottle: Bool {
        setupComplete || (wineCheckComplete && !isInstalling)
    }

    var body: some View {
        VStack(spacing: 24) {
            if setupComplete {
                setupCompleteView
            } else {
                switch step {
                case 0: welcomeView
                case 1: rosettaView
                case 2: wineInstallView
                default: welcomeView
                }
            }
        }
        .frame(width: 420, height: 460)
        .padding(24)
        .alert("Skip Wine Installation?", isPresented: $showSkipConfirmation) {
            Button("Skip") {
                setupComplete = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Wine may be required for some games to run properly.")
        }
        .task {
            await detectSystem()
        }
    }

    private func detectSystem() async {
        twiskyLogger.info("SetupView task started - beginning full system detection")
        let info = await SetupService.shared.detectSystem()
        hasRunDetection = true
        gpuInfo = info.gpuInfo
        gptkInfo = info.gptkInfo
        wineVerification = info.wineVerification
        wineCheckComplete = true

        if let verification = wineVerification {
            switch verification.status {
            case .ready:
                twiskyLogger.info("Wine verified successfully during setup detection")
            case .verifying:
                twiskyLogger.debug("Wine still verifying during setup detection")
            case .failed:
                twiskyLogger.error("Wine verification failed during setup detection: \(verification.message)")
            case .notInstalled:
                twiskyLogger.warning("Wine not found during setup detection")
            }
        }
    }

    // MARK: - Views

    private var welcomeView: some View {
        VStack(spacing: 20) {
            Image(systemName: "wineglass")
                .font(.system(size: 48))
                .foregroundStyle(.tint)

            Text("Welcome to Twisky")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Run Windows games on your Apple Silicon Mac.")
                .font(.body)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: gpuInfo != nil ? "checkmark.circle.fill" : "ellipsis.circle")
                        .foregroundStyle(gpuInfo != nil ? .green : (hasRunDetection ? .secondary : .blue))
                    if let gpu = gpuInfo {
                        Text(gpu.description)
                    } else if hasRunDetection {
                        Text("Detecting GPU...")
                    } else {
                        Text("GPU not detected yet")
                    }
                }
                .font(.body)

                requirementRow("Rosetta 2", satisfied: Rosetta2.isRosettaInstalled())
                requirementRow("Wine 11.9", satisfied: WhiskyWineInstaller.isWhiskyWineInstalled())
                if let gptk = gptkInfo {
                    requirementRow(gptk.description, satisfied: true)
                    if gptk.hasMetalFX {
                        requirementRow("MetalFX Upscaling", satisfied: true)
                    }
                } else if hasRunDetection {
                    requirementRow("Game Porting Toolkit (optional)", satisfied: false)
                } else {
                    requirementRow("Game Porting Toolkit (optional)", satisfied: nil)
                }
            }
            .padding()

            HStack(spacing: 12) {
                Button("Skip") {
                    showSetup = false
                }
                .buttonStyle(.bordered)

                Button("Get Started") {
                    withAnimation { step = 1 }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
            }
        }
    }

    private var rosettaView: some View {
        VStack(spacing: 20) {
            Image(systemName: "cpu")
                .font(.system(size: 40))
                .foregroundStyle(.tint)

            Text("Rosetta 2")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Rosetta 2 translates x86_64 Windows applications to run on Apple Silicon.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if Rosetta2.isRosettaInstalled() {
                Label("Rosetta 2 is already installed", systemImage: "checkmark.circle.fill")
                     .foregroundStyle(.green)
               } else {
                 Text("Rosetta 2 not detected. Install it from Apple's software update.")
                       .foregroundStyle(.secondary)
                         .font(.caption)
                         .multilineTextAlignment(.center)
              }


            if let gptk = gptkInfo {
                VStack(spacing: 4) {
                    Label(gptk.description, systemImage: "checkmark.circle")
                        .font(.caption)
                    if gptk.hasMetalFX {
                        Label("MetalFX upscaling available", systemImage: "sparkles")
                            .font(.caption)
                    }
                }
                .foregroundStyle(.secondary)
            }

            HStack {
                Button("Back") {
                    withAnimation { step = 0 }
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Continue") {
                    withAnimation { step = 2 }
                 }
                 .buttonStyle(.borderedProminent)
               }
        }
    }

    private var wineInstallView: some View {
        VStack(spacing: 16) {
            Image(systemName: "wineglass")
                .font(.system(size: 40))
                .foregroundStyle(.tint)

            Text("Install Wine")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Twisky uses Homebrew to install Wine with full game compatibility.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            progressContent

            if wineCheckComplete && wineVerification?.status == .ready {
                successConfirmationView

                DisclosureGroup("Customize", isExpanded: $showAdvanced) {
                    VStack(spacing: 10) {
                        HStack {
                            Text("Bottle Name")
                                .font(.caption)
                            Spacer()
                            TextField("Default", text: $customName)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 160)
                        }

                        Toggle("Steam Gaming template", isOn: $isSteamTemplate)
                            .font(.caption)

                        Picker("Windows Version", selection: $customWindowsVersion) {
                            ForEach(WinVersion.allCases, id: \.self) { v in
                                Text(v.displayName).tag(v)
                            }
                        }
                        .pickerStyle(.segmented)
                        .font(.caption)

                        Picker("Sync Mode", selection: $customSyncMode) {
                            ForEach(SyncMode.allCases, id: \.self) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .pickerStyle(.segmented)
                        .font(.caption)

                        Picker("Graphics Layer", selection: $customGraphicsLayer) {
                            ForEach(GraphicsLayer.allCases, id: \.self) { g in
                                Text(g.displayName).tag(g)
                            }
                        }
                        .font(.caption)

                        Toggle("MetalFX Upscaling", isOn: $customMetalFX)
                            .font(.caption)

                        if !isSteamTemplate {
                            Toggle("AVX Emulation", isOn: $customAVX)
                                .font(.caption)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .font(.subheadline)
            }

            HStack {
                if isCreatingBottle {
                    ProgressView("Creating bottle...")
                        .controlSize(.small)
                    Spacer()
                } else {
                    if !isInstalling && step > 0 {
                        Button("Back") {
                            withAnimation { step = max(0, step - 1) }
                        }
                        .buttonStyle(.bordered)
                    } else if !isInstalling {
                        Button("Skip Wine") {
                            showSkipConfirmation = true
                        }
                        .buttonStyle(.bordered)
                    }

                    Spacer()

                    if (wineVerification?.status == .ready || installPhase == .done) && !isCreatingBottle {
                        Button("Complete Setup") {
                            completeSetup()
                        }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.return)
                    } else if !isInstalling && canProceedToBottle {
                        Button("I'll skip for now") {
                            showSkipConfirmation = true
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var progressContent: some View {
        if isInstalling {
            installationProgressView
        } else if wineCheckComplete, let verification = wineVerification {
            switch verification.status {
            case .ready:
                ProgressView()
                    .tint(.green)
                    .frame(width: 40, height: 40)
            case .notInstalled:
                wineNotInstalledButton
            case .failed:
                FailedStatusView(verification: verification)
                    .padding(.vertical, 8)
            default:
                VStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(.linear)
                        .frame(width: 280)
                    Text("Verifying Wine status...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            wineNotInstalledButton
        }
    }

    private var installationProgressView: some View {
        VStack(spacing: 12) {
            ProgressView(value: installProgress, total: 1.0)
                .progressViewStyle(.linear)
                .frame(width: 280)

            HStack(spacing: 8) {
                Image(systemName: phaseIcon)
                    .foregroundStyle(installPhase == .done ? .green : .blue)
                Text(installMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if installPhase == .installing || installPhase == .preparing {
                ProgressView()
                    .controlSize(.small)
            }
        }
    }

    private var successConfirmationView: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 32))
                .foregroundStyle(.green)

            Text("Wine Ready")
                .font(.headline)
                .fontWeight(.semibold)

            if wineVerification?.status == .ready {
                if let version = wineVerification?.version {
                    Text(version.version)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text(installMessage.isEmpty ? "Wine was verified successfully." : installMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }

            WineStatusLink(gptkInfo: gptkInfo, wineReady: isWineReady)
        }
    }

    private var wineNotInstalledButton: some View {
        VStack(spacing: 12) {
            Image(systemName: "xmark.circle.dashed")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Label("Wine not found", systemImage: "wineglass.and.bottle")
                .font(.headline)

            VStack(alignment: .leading, spacing: 4) {
                if !WhiskyWineInstaller.isHomebrewInstalled() {
                    Text("Install Homebrew first, then Wine will be installed automatically.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Link("Visit brew.sh", destination: URL(string: "https://brew.sh")!)
                        .font(.caption)
                } else {
                    Label("Wine is required for Windows applications", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Button("Install Wine Now") {
                startInstall()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("i")
        }
    }

    // MARK: - Setup Complete

    private var setupCompleteView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)

            Text("Setup Complete")
                .font(.title2)
                .fontWeight(.semibold)

            if let bottle = createdBottle {
                VStack(spacing: 4) {
                    Label(bottle.name, systemImage: "wineglass")
                        .font(.headline)
                    Text("\(bottle.settings.windowsVersion.displayName) · \(bottle.settings.syncMode.displayName) · \(bottle.settings.graphicsLayer.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        if bottle.settings.metalFX {
                            Text("MetalFX: On")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if bottle.settings.avx {
                            Text("AVX: On")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.bottom, 4)
            }

            VStack(alignment: .leading, spacing: 6) {
                if let gpu = gpuInfo {
                    Label(gpu.description, systemImage: "cpu")
                } else {
                    Label("GPU Info", systemImage: "ellipsis.circle")
                }
                Label("Rosetta 2 ready", systemImage: Rosetta2.isRosettaInstalled() ? "checkmark" : "xmark")
                Label(
                    "Wine \(isWineReady ? "verified" : (wineCheckComplete ? "not installed" : "unknown"))",
                    systemImage: isWineReady ? "checkmark" : (wineCheckComplete && !isWineReady ? "xmark" : "ellipsis")
                )
                if gptkInfo != nil {
                    Label("Game Porting Toolkit ready", systemImage: "checkmark")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Text("You're ready to start using Twisky.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Get Started") {
                showSetup = false
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return)
        }
    }

    // MARK: - Helpers

    private var phaseIcon: String {
        switch installPhase {
        case .preparing: "gearshape.2"
        case .fetching: "antenna.radiowaves.left.and.right"
        case .downloading: "arrow.down.circle"
        case .installing: "hammer"
        case .pouring: "drop"
        case .done: "checkmark.circle"
        }
    }

    private func iconForSatisfaction(_ satisfied: Bool?) -> String {
        guard let s = satisfied else { return "ellipsis.circle" }
        return s ? "checkmark.circle.fill" : "circle"
    }

    private func colorForSatisfaction(_ satisfied: Bool?) -> Color {
        guard let s = satisfied else { return .secondary }
        return s ? .green : .secondary
    }

    private func requirementRow(_ label: String, satisfied: Bool?) -> some View {
        HStack(spacing: 8) {
            Image(systemName: iconForSatisfaction(satisfied))
                .foregroundStyle(colorForSatisfaction(satisfied))
            Text(label).font(.body)
            Spacer()
        }
    }

    private func startInstall() {
        twiskyLogger.info("Starting Wine installation via Homebrew from SetupView, step \(step)")
        withAnimation { isInstalling = true }
        installProgress = 0
        installMessage = "Starting installation..."
        installPhase = .preparing

        Task {
            do {
                try await SetupService.shared.installWine { update in
                    Task { @MainActor in
                        installProgress = update.progress
                        installMessage = update.message
                        installPhase = update.phase
                    }
                }
                await MainActor.run { isInstalling = false }
                twiskyLogger.info("Wine installation completed successfully - triggering status check")
                wineVerification = WhiskyWineInstaller.verifyWineInstalled()
                wineCheckComplete = true
                if let wineVerifier = wineVerification, wineVerifier.status == .ready {
                    twiskyLogger.info("Post-install Wine verification successful")
                } else {
                    twiskyLogger.warning("Post-install verification did not succeed")
                }
            } catch {
                twiskyLogger.error("Wine installation failed: \(error.localizedDescription)")
                installMessage = error.localizedDescription
                isInstalling = false
            }
        }
    }

    private func completeSetup() {
        isCreatingBottle = true
        Task {
            let name = showAdvanced && !customName.isEmpty ? customName : "Default"
            let template: BottleTemplate = isSteamTemplate ? .steam : .gaming
            var customSettings: BottleSettings?
            if showAdvanced {
                var settings = BottleSettings()
                settings.windowsVersion = customWindowsVersion
                settings.syncMode = customSyncMode
                settings.graphicsLayer = customGraphicsLayer
                settings.metalFX = customMetalFX
                settings.avx = customAVX || isSteamTemplate
                customSettings = settings
            }
            let bottle = await SetupService.shared.createBottle(
                name: name,
                template: template,
                customSettings: customSettings
            )
            await MainActor.run {
                createdBottle = bottle
                isCreatingBottle = false
                setupComplete = true
            }
        }
    }

    // MARK: - Subviews

    struct WineStatusLink: View {
        let gptkInfo: GPTKInfo?
        let wineReady: Bool

        var body: some View {
            VStack(spacing: 4) {
                Label(
                    "Wine \(wineReady ? "verified" : "not installed")",
                    systemImage: wineReady ? "checkmark.circle.fill" : "xmark.circle.dashed"
                )
                .font(.caption)
                .foregroundStyle(wineReady ? .green : .secondary)
                if gptkInfo != nil {
                    Label("Game Porting Toolkit available", systemImage: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
        }
    }

    struct FailedStatusView: View {
        let verification: WhiskyWineInstaller.WineVerification
        @State private var retrying = false
        @State private var diagnostics: WhiskyWineInstaller.WineDiagnostics?
        @State private var showCopiedAlert = false

        var body: some View {
            VStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 24))
                    .foregroundStyle(.orange)

                Text("Verification Failed")
                    .font(.headline)

                Text(verification.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let diag = diagnostics {
                    Divider().padding(.vertical, 4)
                    ScrollView(.horizontal, showsIndicators: false) {
                        Text(diag.summary)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: 280)
                    .padding(8)
                    .background(.quaternary.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                HStack(spacing: 8) {
                    Button(retrying ? "Retrying..." : "Retry") {
                        twiskyLogger.info("Retry button pressed, re-running Wine verification")
                        retrying = true
                        Task {
                            let result = WhiskyWineInstaller.verifyWineInstalled()
                            twiskyLogger.info("Retry verification result: \(result.status.rawValue) - \(result.message)")
                            await MainActor.run {
                                retrying = false
                            }
                        }
                    }
                    .disabled(retrying)
                    .buttonStyle(.bordered)

                    Button("Copy Diagnostics") {
                        if let diag = diagnostics {
                            let pasteboard = NSPasteboard.general
                            pasteboard.clearContents()
                            pasteboard.setString(diag.summary, forType: .string)
                            showCopiedAlert = true
                        }
                    }
                    .buttonStyle(.bordered)
                }
            }
            .task {
                diagnostics = WhiskyWineInstaller.diagnoseWine()
            }
            .alert("Copied", isPresented: $showCopiedAlert) {
                Button("OK") {}
            } message: {
                Text("Wine diagnostics copied to clipboard.")
            }
        }
    }

    // MARK: - Models

    struct Update {
        let message: String
        let phase: WhiskyWineInstaller.InstallPhase
        let progress: Double
    }
}
