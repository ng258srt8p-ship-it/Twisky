import SwiftUI
import TwiskyKit

struct BottomBarModifier: ViewModifier {
    let content: AnyView

    init<Content: View>(@ViewBuilder content: () -> Content) {
        self.content = AnyView(content())
    }

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            content
            Divider()
            self.content
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.regularMaterial)
        }
    }
}

extension View {
    func bottomBar<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        modifier(BottomBarModifier(content: content))
    }
}

struct BottomBar: View {
    let bottle: Bottle

    private var escapedBottleName: String {
        bottle.name.replacingOccurrences(of: "'", with: "'\\''")
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                try? WhiskyWineInstaller.runWine(command: "winecfg", prefix: bottle.winePrefixPath.path)
            } label: {
                Label("Winecfg", systemImage: "terminal")
            }
            .buttonStyle(.borderedProminent)

            Button {
                let script = """
                tell application "Terminal"
                    activate
                    do script "export WINEPREFIX='\(escapedBottleName)'; export WINEMSYNC=1; export WINEESYNC=1"
                end tell
                """
                var error: NSDictionary?
                NSAppleScript(source: script)?.executeAndReturnError(&error)
            } label: {
                Label("Terminal", systemImage: "terminal")
            }
            .buttonStyle(.bordered)

            Spacer()

            Button {
                NSWorkspace.shared.selectFile(
                    nil, inFileViewerRootedAtPath: "\(bottle.winePrefixPath)/drive_c"
                )
            } label: {
                Image(systemName: "folder")
            }
            .buttonStyle(.bordered)
        }
    }
}
