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
            PaperSection(session: session)
            DisplaySection(session: session)

            // The squares are only set up when the reader is writing in them.
            if session.settings.showsGrid {
                WorksheetSection(session: session, characterSize: $characterSize)
            }

            PagesSection(session: session)

            #if os(iOS)
            // The Mac has these in its View menu; the phone and the tablet
            // have no menu to put them in.
            ZoomSection(session: session)
            #endif
        }
        .formStyle(.grouped)
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .frame(minWidth: 300, minHeight: 280)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .onAppear { characterSize = session.settings.characterSize }
        // The size can also be set from outside the slider, and the readout
        // and the counts under it follow it when it is.
        .onChange(of: session.settings.characterSize) { _, size in
            characterSize = size
        }
    }
}

/// The paper the worksheet is printed on.
private struct PaperSection: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Section("Paper") {
            Picker("Paper", selection: $session.settings.paperSize) {
                ForEach(PaperSize.allCases) { paper in
                    Text(paper.name).tag(paper)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
        }
    }
}

/// What a page shows: the pinyin, the squares, the colours of the tones.
private struct DisplaySection: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Section("What the page shows") {
            Toggle("Show pinyin", isOn: $session.settings.showsPinyin)
            Toggle("Practice worksheet", isOn: $session.settings.showsGrid)
            Text("Squares to write the characters in, with the pinyin under each one.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Toggle("Colour pinyin by tone", isOn: $session.settings.showsToneColors)
        }
    }
}

/// The squares of the worksheet: their lines, and how big they are.
private struct WorksheetSection: View {
    @Bindable var session: WorksheetSession
    @Binding var characterSize: CGFloat

    var body: some View {
        Section {
            Toggle("Show grid lines", isOn: $session.settings.showsGridLines)

            #if os(iOS)
            CharacterSizeRow(characterSize: $characterSize) { session.settings.characterSize = $0 }
            #endif

            LabeledContent("Characters per row") {
                Text("\(preview.cellsPerRow)")
                    .monospacedDigit()
            }
            LabeledContent("Rows on this page") {
                Text("\(rowsOnAPage)")
                    .monospacedDigit()
            }
        } header: {
            Text("Worksheet")
        } footer: {
            #if os(macOS)
            // On the Mac a slider in a row of a grouped form is laid out in
            // the column the form keeps for its controls, and in an inspector
            // that column can be no wider than the knob of the slider. Under
            // the section the slider has the width of the inspector.
            CharacterSizeRow(characterSize: $characterSize) { session.settings.characterSize = $0 }
                .padding(.top, 4)
            #endif
        }
    }

    /// How many rows fit on a page of the text being shown: a page that
    /// carries a heading holds one row fewer.
    private var rowsOnAPage: Int {
        let isTitled = session.pages.indices.contains(session.index)
            ? !session.pages[session.index].title.isEmpty
            : false
        return isTitled ? preview.rowsPerPageAfterHeading : preview.rowsPerPage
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

/// The size of the characters, and the slider that sets it.
struct CharacterSizeRow: View {
    @Binding var characterSize: CGFloat
    /// What to do when the drag ends.
    ///
    /// The pages are laid out again when the drag ends, not at every step
    /// of it: laying a long text out again for every step is slow.
    let onCommit: (CGFloat) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Character size")
                    .foregroundStyle(.primary)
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
                    if !editing { onCommit(characterSize) }
                }
            )
            .frame(maxWidth: .infinity)
        }
    }
}

#if os(iOS)
/// How large the page is drawn.
private struct ZoomSection: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Section("Zoom") {
            HStack {
                Button {
                    session.zoomOut()
                } label: {
                    Label("Smaller", systemImage: "minus.magnifyingglass")
                }
                .labelStyle(.iconOnly)

                Spacer()

                Text(session.settings.zoom.map { "\(Int(($0 * 100).rounded()))%" } ?? "Fit")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    session.zoomIn()
                } label: {
                    Label("Larger", systemImage: "plus.magnifyingglass")
                }
                .labelStyle(.iconOnly)
            }

            Button("Fit to the window") { session.zoomToFit() }
                .disabled(session.settings.zoom == nil)
        }
    }
}
#endif

/// How the pages are shown.
private struct PagesSection: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Section("Pages") {
            Picker("Show", selection: $session.settings.navigation) {
                ForEach(NavigationMode.allCases) { mode in
                    Text(mode.name).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
        }
    }
}
