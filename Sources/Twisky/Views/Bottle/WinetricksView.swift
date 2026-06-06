import SwiftUI
import TwiskyKit

struct WinetricksView: View {
    let bottle: Bottle
    @State private var installingVerb: String?

    var body: some View {
        List {
            ForEach(WinetricksComponent.WinetricksCategory.allCases) { category in
                Section(category.rawValue) {
                    let components = Winetricks.components.filter { $0.category == category }
                    ForEach(components) { component in
                        WinetricksRow(
                            component: component,
                            isInstalling: installingVerb == component.verb,
                            install: { startInstall(component) }
                        )
                    }
                }
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: true))
        .navigationTitle("Winetricks")
    }

    private func startInstall(_ component: WinetricksComponent) {
        installingVerb = component.verb
        Task {
            try? await Winetricks.install(verb: component.verb, prefix: bottle.winePrefixPath.path)
            installingVerb = nil
        }
    }
}

private struct WinetricksRow: View {
    let component: WinetricksComponent
    let isInstalling: Bool
    let install: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(component.name)
                    .font(.body)
                Text(component.verb)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isInstalling {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button("Install", action: install)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}
