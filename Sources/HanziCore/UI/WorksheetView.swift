import SwiftUI

/// A single 田字格 cell: a square with a dashed cross, holding one character.
public struct WorksheetCellView: View {
    public let cell: WorksheetCell?
    /// The layout the cell is drawn in.
    public let layout: WorksheetLayout
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    public init(cell: WorksheetCell?, layout: WorksheetLayout = .standard) {
        self.cell = cell
        self.layout = layout
    }

    public var body: some View {
        ZStack {
            Rectangle()
                .fill(WorksheetTheme.paper)
                .frame(width: layout.cellWidth, height: layout.cellHeight)
                .overlay {
                    if layout.showsGridLines {
                        Rectangle()
                            .stroke(WorksheetTheme.grid(highContrast: colorSchemeContrast == .increased), lineWidth: 1)
                    }
                }
                .overlay {
                    if layout.showsGridLines {
                        // The dashed cross that makes the square a 田字格.
                        Path { path in
                            path.move(to: CGPoint(x: layout.cellWidth / 2, y: 0))
                            path.addLine(to: CGPoint(x: layout.cellWidth / 2, y: layout.cellHeight))
                            path.move(to: CGPoint(x: 0, y: layout.cellHeight / 2))
                            path.addLine(to: CGPoint(x: layout.cellWidth, y: layout.cellHeight / 2))
                        }
                        .stroke(
                            WorksheetTheme.grid(highContrast: colorSchemeContrast == .increased).opacity(0.45),
                            style: StrokeStyle(lineWidth: 0.5, dash: [2, 2])
                        )
                    }
                }

            if let cell {
                Text(String(cell.character))
                    .font(WorksheetFonts.character(size: layout.characterFontSize))
                    .foregroundStyle(WorksheetTheme.character)
            }
        }
        .frame(width: layout.cellWidth, height: layout.cellHeight)
        // The character and the pinyin under it are one thing to a reader,
        // and they are said as one thing here. The pinyin itself is drawn
        // in the row, and is hidden from a screen reader there.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WorksheetAccessibility.label(for: cell))
    }
}

/// One worksheet row: the cells, then the pinyin written under them.
///
/// The row is only as long as the text in it, and the punctuation is written
/// after the square of the character it follows: it has no square of its own,
/// and it takes none of the room the pinyin needs.
public struct WorksheetRowView: View {
    public let row: WorksheetRow
    /// The layout the row is drawn in.
    public let layout: WorksheetLayout
    /// Whether the pinyin is written under the characters.
    public let showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    public let showsToneColors: Bool

    public init(
        row: WorksheetRow,
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) {
        self.row = row
        self.layout = layout
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(row.cells, id: \.id) { cell in
                    WorksheetCellView(cell: cell, layout: layout)
                    if !cell.trailing.isEmpty {
                        Text(cell.trailing)
                            .font(WorksheetFonts.character(size: layout.characterFontSize))
                            .foregroundStyle(WorksheetTheme.character)
                            .frame(
                                width: layout.punctuationWidth,
                                height: layout.cellHeight,
                                alignment: .bottomLeading
                            )
                            // The cell says the punctuation with the
                            // character it belongs to.
                            .accessibilityHidden(true)
                    }
                }
            }
            HStack(spacing: 0) {
                ForEach(row.cells, id: \.id) { cell in
                    Text(cell.pinyin)
                        .font(WorksheetFonts.pinyin(size: layout.pinyinFontSize))
                        .foregroundStyle(pinyinColor(of: cell))
                        .lineLimit(1)
                        // The pinyin under a square is sized to fit its
                        // square: 9 pt is as much as the narrowest square
                        // holds. Bringing it down a little is for a syllable
                        // the layout cannot know the width of.
                        .minimumScaleFactor(0.9)
                        .frame(width: layout.cellWidth, height: layout.pinyinHeight)
                        // The room of the pinyin is kept when it is not
                        // written, so that the rows of a sheet do not move
                        // and the sheet is cut the same way.
                        .opacity(showsPinyin ? 1 : 0)
                        // The cell above says the pinyin with its character.
                        .accessibilityHidden(true)
                    if !cell.trailing.isEmpty {
                        Color.clear
                            .frame(width: layout.punctuationWidth, height: layout.pinyinHeight)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(.bottom, layout.rowSpacing)
    }

    /// The colour of the pinyin: the colour of its tone when the reader has
    /// asked for tone colours, and otherwise the quiet grey that leaves the
    /// character the thing the eye lands on.
    private func pinyinColor(of cell: WorksheetCell) -> Color {
        guard showsToneColors, let syllable = cell.syllable else { return WorksheetTheme.pinyin }
        return WorksheetTheme.tone(syllable.tone, otherwise: WorksheetTheme.pinyin)
    }
}

/// A group of characters sharing a medial.
public struct WorksheetGroupView: View {
    public let group: WorksheetGroup
    /// The layout the group is drawn in.
    public let layout: WorksheetLayout
    /// Whether the pinyin is written under the characters.
    public let showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    public let showsToneColors: Bool

    public init(
        group: WorksheetGroup,
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) {
        self.group = group
        self.layout = layout
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(group.rows) { row in
                WorksheetRowView(
                    row: row,
                    layout: layout,
                    showsPinyin: showsPinyin,
                    showsToneColors: showsToneColors
                )
            }
        }
    }
}

/// A finished worksheet, rendered as a page.
public struct WorksheetView: View {
    public let worksheet: Worksheet
    /// The layout the worksheet is drawn in.
    public let layout: WorksheetLayout
    /// Whether the pinyin is written under the characters.
    public let showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    public let showsToneColors: Bool

    public init(
        worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) {
        self.worksheet = worksheet
        self.layout = layout
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18 * layout.scale) {
            ForEach(worksheet.groups) { group in
                WorksheetGroupView(
                    group: group,
                    layout: layout,
                    showsPinyin: showsPinyin,
                    showsToneColors: showsToneColors
                )
            }
        }
        .padding(.horizontal, layout.margin * layout.scale)
        .padding(.bottom, layout.margin * layout.scale)
    }
}
