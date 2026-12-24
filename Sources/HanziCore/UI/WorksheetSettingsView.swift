import SwiftUI

/// The page setup of the worksheet: the paper it is printed on, the lines of
/// the grid, the size of the characters, and how the pages are shown.
public struct WorksheetSettingsView: View {
    /// The model the settings belong to.
    @Bindable var session: WorksheetSession
    @Environment(\.dismiss) private var dismiss
    /// The character size while the slider is being dragged.
    ///
    /// The size is set when the drag ends: laying the pages out again for
    /// every step of the slider is slow.
    @State private var characterSize: CGFloat = WorksheetLayout.standard.characterSize
    /// Whether the sheet carries a button that closes it. An inspector does
    /// not: it stays open beside the page.
    private let showsDoneButton: Bool

    public init(session: WorksheetSession, showsDoneButton: Bool = true) {
        self.session = session
        self.showsDoneButton = showsDoneButton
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

            Section("Display") {
                Toggle("Show pinyin", isOn: $session.settings.showsPinyin)
                Toggle("Practice worksheet", isOn: $session.settings.showsGrid)
                Toggle("Tone colours", isOn: $session.settings.showsToneColors)
            }

            Section("Worksheet") {
                Toggle("Show grid lines", isOn: $session.settings.showsGridLines)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Character size")
                        Spacer()
                        Text("\(Int(characterSize)) pt")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(
                        value: $characterSize,
                        in: WorksheetLayout.characterSizeRange,
                        step: 2,
                        onEditingChanged: { editing in
                            // The pages are laid out again when the drag
                            // ends, not at every step of it.
                            if !editing { session.settings.characterSize = characterSize }
                        }
                    )
                }

                LabeledContent("Across the page", value: "\(preview.cellsPerRow)")
                LabeledContent("Rows on a page", value: "\(preview.rowsPerPage)")
            }

            Section("Pages") {
                Picker("Show", selection: $session.settings.navigation) {
                    ForEach(NavigationMode.allCases) { mode in
                        Text(mode.name).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                #if os(macOS)
                Toggle("Two-finger swipe turns the page", isOn: $session.settings.swipesTurnPages)
                #endif
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Page Setup")
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .frame(minWidth: 300, minHeight: 280)
        .onAppear { characterSize = session.settings.characterSize }
    }

    /// The layout the chosen size would make, before it is set.
    private var preview: WorksheetLayout {
        WorksheetLayout(
            paperSize: session.settings.paperSize,
            characterSize: characterSize,
            showsGridLines: session.settings.showsGridLines
        )
    }
}
