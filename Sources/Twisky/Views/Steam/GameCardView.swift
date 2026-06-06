import SwiftUI
import TwiskyKit

struct GameCardView: View {
    let game: SteamGame
    var bottle: Bottle?
    @State private var isHovering = false
    @State private var showCopiedToast = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(game.apiType.color.opacity(0.3))
                    .aspectRatio(2.14, contentMode: .fit)
                    .overlay {
                        Image(systemName: "gamecontroller")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(game.name)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                        Spacer()
                        APIStatusBadge(apiType: game.apiType)
                    }
                    Text(game.developer)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(8)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(6)
            }

            HStack(spacing: 8) {
                Button {
                    launchGame()
                } label: {
                    Label("Play", systemImage: "play.fill")
                        .font(.caption)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .accessibilityLabel("Play \(game.name)")

                Button {
                    revealInFinder()
                } label: {
                    Image(systemName: "folder")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel("Show \(game.name) in Finder")

                Button {
                    copyInstallPath()
                    showCopiedToast = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        showCopiedToast = false
                    }
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel("Copy install path")
                .overlay(alignment: .topTrailing) {
                    if showCopiedToast {
                        Text("Copied")
                            .font(.caption2)
                            .foregroundStyle(.green)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.regularMaterial)
                            .clipShape(Capsule())
                            .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .topTrailing)))
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(.separator, lineWidth: 0.5)
        )
        .scaleEffect(isHovering ? 1.02 : 1.0)
        .shadow(color: .black.opacity(isHovering ? 0.12 : 0.06), radius: isHovering ? 12 : 4, y: isHovering ? 4 : 2)
        .animation(.interactiveSpring(response: 0.3), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
        .contentShape(.rect)
        .contextMenu {
            Button("Play") { launchGame() }
            Button("Show in Finder") { revealInFinder() }
            Button("Copy Install Path") { copyInstallPath() }
            Divider()
            Button("Remove from Library", role: .destructive) {}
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
}

struct APIStatusBadge: View {
    let apiType: APIType

    var body: some View {
        Text(apiType.rawValue)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(apiType.color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(apiType.color.opacity(0.15))
            .clipShape(.capsule)
    }
}

struct GameListRow: View {
    let game: SteamGame

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 6)
                .fill(game.apiType.color.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "gamecontroller")
                        .foregroundStyle(game.apiType.color)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(game.name)
                    .font(.body)
                Text(game.developer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            APIStatusBadge(apiType: game.apiType)
            Text(game.formattedSize)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}
