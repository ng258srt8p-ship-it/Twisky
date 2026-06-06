import SwiftUI
import TwiskyKit

struct GameDetailSheet: View {
    let game: SteamGame
    var bottle: Bottle?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroSection
                actionSection
                aboutSection
            }
            .padding(20)
        }
        .background(.background)
        .navigationTitle(game.name)
    }

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 14)
                .fill(game.apiType.color.opacity(0.15))
                .aspectRatio(2.8, contentMode: .fit)
                .overlay {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 48))
                        .foregroundStyle(.tertiary)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(game.name)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                HStack(spacing: 8) {
                    Text(game.developer)
                        .accessibilityLabel("Developer: \(game.developer)")
                    APIStatusBadge(apiType: game.apiType)
                    Text(game.formattedSize)
                }
                .font(.callout)
                .foregroundStyle(.white.opacity(0.8))
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(
                colors: [.clear, .black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            ))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button { launchGame() } label: {
                    Label("Play", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(bottle == nil)

                Button { revealInFinder() } label: {
                    Image(systemName: "folder")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityLabel("Show in Finder")
            }

            HStack(spacing: 12) {
                Button { revealInFinder() } label: {
                    Label("Show Install Location", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button { copyInstallPath() } label: {
                    Label("Copy Path", systemImage: "doc.on.doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        }
    }

    private func launchGame() {
        guard let bottle else { return }
        try? Wine.launchExecutable(path: game.installPath, bottle: bottle)
    }

    private func revealInFinder() {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: URL(fileURLWithPath: game.installPath).deletingLastPathComponent().path)
    }

    private func copyInstallPath() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(game.installPath, forType: .string)
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("About This Game")
                .font(.headline)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("Graphics API:")
                    Spacer()
                    Text(game.apiType.rawValue)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Text("Install Size:")
                    Spacer()
                    Text(game.formattedSize)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Text("Install Path:")
                    Spacer()
                    Text(game.installPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            .font(.body)
            .padding(.vertical, 4)

            Text("This game is configured to run with \(game.apiType.rawValue) graphics translation. Performance may vary based on your Mac model and system configuration.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}
