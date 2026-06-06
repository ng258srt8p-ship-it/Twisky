import Foundation
import TwiskyKit

@MainActor
final class SetupService {
    static let shared = SetupService()

    private init() {}

    struct SystemInfo {
        let gpuInfo: GPUDetector.GPUInfo?
        let gptkInfo: GPTKInfo?
        let wineVerification: WhiskyWineInstaller.WineVerification?
    }

    func detectSystem() async -> SystemInfo {
        let gpuInfo = await GPUDetector.detect()

        let gptkInfo: GPTKInfo?
        do {
            gptkInfo = try GPTKDetector.detect()
        } catch {
            twiskyLogger.warning("GPTK detection failed: \(error.localizedDescription)")
            gptkInfo = nil
        }

        let wineVerification = WhiskyWineInstaller.verifyWineInstalled()

        return SystemInfo(
            gpuInfo: gpuInfo,
            gptkInfo: gptkInfo,
            wineVerification: wineVerification
        )
    }

    func createBottle(
        name: String,
        template: BottleTemplate,
        customSettings: BottleSettings? = nil
    ) async -> Bottle {
        await BottleVM.shared.createBottle(
            name: name,
            template: template,
            settings: customSettings
        )
    }

    func installWine(progress: @escaping @Sendable (WhiskyWineInstaller.ProgressUpdate) -> Void) async throws {
        try await WhiskyWineInstaller.installWineViaHomebrew(progress: progress)
    }
}
