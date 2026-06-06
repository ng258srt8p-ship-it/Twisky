import SwiftUI
import TwiskyKit

struct BottleCreationView: View {
    @EnvironmentObject var bottleVM: BottleVM
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var selectedTemplate: BottleTemplate = .gaming
    @State private var isCreating = false
    @State private var creationError: String?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "wineglass")
                .font(.system(size: 36))
                .foregroundStyle(.tint)

            Text("New Bottle")
                .font(.title2)
                .fontWeight(.semibold)

            TextField("Bottle Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .disabled(isCreating)
                .accessibilityLabel("Bottle name")
                .accessibilityHint("A name for your new Wine bottle")

            templatePicker

            if let error = creationError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .accessibilityLabel("Error: \(error)")
            }

            HStack(spacing: 12) {
                Button(isCreating ? "Creating..." : "Cancel") {
                    if !isCreating { dismiss() }
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.escape)
                .disabled(isCreating)

                Button(isCreating ? "Creating..." : "Create") {
                    isCreating = true
                    creationError = nil
                    Task { @MainActor in
                        let bottleName = name.isEmpty ? selectedTemplate.rawValue : name
                        _ = await bottleVM.createBottle(name: bottleName, template: selectedTemplate)
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
                .disabled(isCreating)
            }
        }
        .padding(24)
        .frame(width: 360)
    }

    private var templatePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Template").font(.headline)

            ForEach(BottleTemplate.allCases) { template in
                TemplateRow(
                    template: template,
                    isSelected: selectedTemplate == template,
                    select: { selectedTemplate = template }
                )
            }
        }
        .frame(width: 280)
    }
}

private struct TemplateRow: View {
    let template: BottleTemplate
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        HStack {
            Image(systemName: isSelected ? "circle.fill" : "circle")
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(template.rawValue).font(.body)
                    if template == .gaming {
                        Text("Recommended")
                            .font(.caption2)
                            .foregroundStyle(.tint)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(.tint.opacity(0.15))
                            .clipShape(.capsule)
                    }
                }
                Text(template.description).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .contentShape(.rect)
        .onTapGesture(perform: select)
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.08) : .clear)
        )
    }
}
