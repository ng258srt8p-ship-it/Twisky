import TwiskyKitV2
import SwiftUI

struct ProgramsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var bottleVM: BottleVM
    @State private var searchText = ""
    @State private var selectedProgram: Program?
    @State private var showRunAlert = false

    var filteredPrograms: [Program] {
        if searchText.isEmpty {
            return bottleVM.programs
        }
        return bottleVM.programs.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                if filteredPrograms.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Programs Found")
                            .font(.headline)
                        Text("Add Windows programs to run them in this bottle.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredPrograms) { program in
                        HStack {
                            Image(systemName: programIcon(for: program))
                                .foregroundColor(.blue)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(program.name)
                                    .font(.body)
                                Text(program.executablePath)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                if let lastRun = program.lastRun {
                                    Text(lastRun, style: .date)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                if program.runCount > 0 {
                                    Text("\(program.runCount) runs")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedProgram = program
                            showRunAlert = true
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search programs")
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Add Program") {}
                        }
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { dismiss() }
                        }
                    }
                }
            }
            .navigationTitle("Programs")
            .alert("Run Program", isPresented: $showRunAlert) {
                Button("Run", role: .destructive) {
                    if let program = selectedProgram {
                        Task {
                            await bottleVM.runProgram(program)
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if let program = selectedProgram {
                    Text("Run \(program.name)?")
                }
            }
        }
        .frame(width: 600, height: 400)
    }

    private func programIcon(for program: Program) -> String {
        switch program.programType {
        case .exe: return "doc.badge.gearshape"
        case .msi: return "package"
        case .batch: return "terminal"
        case .shortcut: return "link"
        case .unknown: return "questionmark.circle"
        }
    }
}
