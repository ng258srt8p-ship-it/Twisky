import SwiftUI

struct ActionView: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .padding(8)
        .background(.quaternary.opacity(0.2))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct RenameSheet: View {
    @Environment(\.dismiss) var dismiss
    let currentName: String
    @Binding var name: String
    let onRename: (String) -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Rename Bottle")
                .font(.headline)
            TextField("Bottle Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 250)
                .onSubmit {
                    guard !name.isEmpty && name != currentName else {
                        dismiss()
                        return
                    }
                    onRename(name)
                    dismiss()
                }
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(.bordered)
                Button("Rename") {
                    guard !name.isEmpty && name != currentName else {
                        dismiss()
                        return
                    }
                    onRename(name)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty || name == currentName)
            }
        }
        .padding(20)
    }
}
