import XCTest
import Foundation
@testable import TwiskyKit

final class WineVerificationTests: XCTestCase {
    func testWineVerificationStatusNotInstalled() {
        let verification = WhiskyWineInstaller.WineVerification(
            status: .notInstalled,
            version: nil,
            message: "Wine not found"
        )
        XCTAssertEqual(verification.status, .notInstalled)
        XCTAssertNil(verification.version)
        XCTAssertEqual(verification.message, "Wine not found")
    }

    func testWineVerificationStatusReady() {
        let version = WhiskyWineInstaller.WineVersion(version: "wine-9.0", path: "/opt/homebrew/bin/wine")
        let verification = WhiskyWineInstaller.WineVerification.ready(version: "wine-9.0", path: "/opt/homebrew/bin/wine")
        XCTAssertEqual(verification.status, .ready)
        XCTAssertNotNil(verification.version)
        XCTAssertEqual(verification.version?.version, "wine-9.0")
        XCTAssertEqual(verification.version?.path, "/opt/homebrew/bin/wine")
        XCTAssertEqual(verification.message, "Wine is ready")
    }

    func testWineVerificationStatusFailed() {
        let verification = WhiskyWineInstaller.WineVerification.failed(reason: "Process exited with code 1")
        XCTAssertEqual(verification.status, .failed)
        XCTAssertNil(verification.version)
        XCTAssertEqual(verification.message, "Process exited with code 1")
    }

    func testWineVerificationStaticVerifying() {
        let verification = WhiskyWineInstaller.WineVerification.verifying
        XCTAssertEqual(verification.status, .verifying)
        XCTAssertNil(verification.version)
        XCTAssertEqual(verification.message, "Verifying Wine...")
    }

    func testInstallPhaseProgressValues() {
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.preparing.defaultProgress, 0.0)
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.fetching.defaultProgress, 0.1)
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.downloading.defaultProgress, 0.3)
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.installing.defaultProgress, 0.5)
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.pouring.defaultProgress, 0.75)
        XCTAssertEqual(WhiskyWineInstaller.InstallPhase.done.defaultProgress, 1.0)
    }

    func testProgressUpdateCreation() {
        let update = WhiskyWineInstaller.ProgressUpdate(
            phase: .downloading,
            progress: 0.25,
            message: "Downloading wine package..."
        )
        XCTAssertEqual(update.phase, .downloading)
        XCTAssertEqual(update.progress, 0.25)
        XCTAssertEqual(update.message, "Downloading wine package...")
    }

    func testWineVersionUnknown() {
        let version = WhiskyWineInstaller.WineVersion.unknown(path: "/some/path/wine")
        XCTAssertEqual(version.version, "Unknown")
        XCTAssertEqual(version.path, "/some/path/wine")
    }

    func testVerifyBottleStructureMissingPrefix() async {
        let result = await WhiskyWineInstaller.verifyBottleStructure(path: "/nonexistent/path/that/does/not/exist")
        XCTAssertFalse(result)
    }

    func testWineVersionProperties() {
        let version = WhiskyWineInstaller.WineVersion(version: "wine-8.0", path: "/usr/bin/wine")
        XCTAssertNotNil(version.id)
        XCTAssertEqual(version.version, "wine-8.0")
        XCTAssertEqual(version.path, "/usr/bin/wine")
    }
}