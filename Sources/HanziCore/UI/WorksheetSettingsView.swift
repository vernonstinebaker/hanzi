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
    /// The settings as they were when the sheet was opened.
    ///
    /// The settings are the reader's as soon as they are changed, and are
    /// remembered as soon as they are. A sheet that can be dismissed with
    /// Cancel has to put them back, or Cancel would be a button that does
    /// nothing.
    @State private var openedWith: WorksheetSettings?
    /// Whether the sheet carries the buttons that close it. An inspector does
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
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { cancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .onAppear {
            characterSize = session.settings.characterSize
            openedWith = session.settings
        }
        // The size can also be set from outside the slider, and the readout
        // and the counts under it follow it when it is.
        .onChange(of: session.settings.characterSize) { _, size in
            characterSize = size
        }
    }

    /// Puts the settings back the way they were when the sheet was opened,
    /// and closes it.
    private func cancel() {
        if let openedWith { session.settings = openedWith }
        dismiss()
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

/// What a page shows: a page to read or a worksheet to write in, the
/// pinyin, and the colours of the tones.
private struct DisplaySection: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Section {
            Picker("Show", selection: $session.settings.showsGrid) {
                Text("Read").tag(false)
                Text("Worksheet").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)

            Toggle("Show pinyin", isOn: $session.settings.showsPinyin)
            // A control that changes nothing is disabled, rather than left
            // looking as though it does.
            Toggle("Colour pinyin by tone", isOn: $session.settings.showsToneColors)
                .disabled(!session.settings.showsPinyin)
        } header: {
            Text("What the page shows")
        } footer: {
            // What a setting does is said under the settings it belongs to,
            // where a form says such things, and not as a row of its own.
            Text("A page to read shows the characters with the pinyin under each one. A worksheet gives each character a square to write it in.")
        }
    }
}

/// The squares of the worksheet: their lines, and how big they are.
private struct WorksheetSection: View {
    @Bindable var session: WorksheetSession
    @Binding var characterSize: CGFloat

    var body: some View {
        Section("Worksheet") {
            Toggle("Show grid lines", isOn: $session.settings.showsGridLines)

            CharacterSizeRow(characterSize: $characterSize) { session.settings.characterSize = $0 }

            LabeledContent("Characters per row") {
                Text("\(preview.cellsPerRow)")
                    .monospacedDigit()
            }
            LabeledContent("Rows on this page") {
                Text("\(rowsOnAPage)")
                    .monospacedDigit()
            }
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
///
/// It is the row a form draws a slider as: the label, and the slider in the
/// column the form keeps for its controls. The size is written under the
/// label, so that it is seen as well as heard.
struct CharacterSizeRow: View {
    @Binding var characterSize: CGFloat
    /// What to do when the drag ends.
    ///
    /// The pages are laid out again when the drag ends, not at every step
    /// of it: laying a long text out again for every step is slow.
    let onCommit: (CGFloat) -> Void

    var body: some View {
        Slider(
            value: $characterSize,
            in: WorksheetLayout.characterSizeRange,
            step: 2,
            label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Character size")
                    Text("\(Int(characterSize)) pt")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            },
            onEditingChanged: { editing in
                if !editing { onCommit(characterSize) }
            }
        )
        .accessibilityValue(Text("\(Int(characterSize)) points"))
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
                        .labelStyle(.iconOnly)
                        .frame(width: Self.hitTarget, height: Self.hitTarget)
                        .contentShape(Rectangle())
                }

                Spacer()

                Text(session.settings.zoom.map { "\(Int(($0 * 100).rounded()))%" } ?? "Fit")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    session.zoomIn()
                } label: {
                    Label("Larger", systemImage: "plus.magnifyingglass")
                        .labelStyle(.iconOnly)
                        .frame(width: Self.hitTarget, height: Self.hitTarget)
                        .contentShape(Rectangle())
                }
            }

            Button("Fit to the window") { session.zoomToFit() }
                .disabled(session.settings.zoom == nil)
        }
    }

    /// The square a button of the section can be hit in: a magnifying glass
    /// is a small mark, and a small mark is a small thing to hit.
    private static let hitTarget: CGFloat = 44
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
