import SwiftUI

/// The page setup of the worksheet: the paper it is printed on, the lines of
/// the grid, and the size of the characters.
public struct WorksheetSettingsView: View {
    /// The model the settings belong to.
    @Bindable var session: WorksheetSession
    @Environment(\.dismiss) private var dismiss

    public init(session: WorksheetSession) {
        self.session = session
    }

    public var body: some View {
        Form {
            Section("Paper") {
                Picker("Paper", selection: $session.settings.paperSize) {
                    ForEach(PaperSize.allCases) { paper in
                        Text(paper.name).tag(paper)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Section("Worksheet") {
                Toggle("Show grid lines", isOn: $session.settings.showsGridLines)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Character size")
                        Spacer()
                        Text("\(Int(session.settings.characterSize)) pt")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $session.settings.characterSize, in: WorksheetLayout.characterSizeRange, step: 2)
                }

                LabeledContent("Across the page", value: "\(session.layout.cellsPerRow)")
                LabeledContent("Rows on a page", value: "\(session.layout.rowsPerPage)")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Page Setup")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .frame(minWidth: 340, minHeight: 280)
    }
}
