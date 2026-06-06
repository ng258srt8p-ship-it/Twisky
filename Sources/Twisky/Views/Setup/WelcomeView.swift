import SwiftUI

struct WelcomeView: View {
    @Binding var showSetup: Bool

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "wineglass")
                .font(.system(size: 60))
                .foregroundStyle(.tint)

            Text("Welcome to Twisky")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Run Windows games on your Apple Silicon Mac.")
                .font(.body)
                .foregroundStyle(.secondary)

            Button("Get Started") {
                showSetup = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
    }
}
