import SwiftUI

/// The text as it is read: the characters on their own, with the pinyin
/// under each of them, flowing like the lines of a book.
///
/// There are no squares around the characters here. The squares belong to the
/// worksheet, which is the same text laid out to be written in.
public struct ReadingTextView: View {
    let worksheet: Worksheet
    let layout: WorksheetLayout
    let showsPinyin: Bool
    let showsToneColors: Bool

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
        VStack(alignment: .leading, spacing: layout.readingLineSpacing) {
            ForEach(worksheet.lines) { line in
                ReadingFlowLayout(
                    unitSpacing: layout.readingSpacing,
                    lineSpacing: layout.readingLineSpacing
                ) {
                    ForEach(line.cells, id: \.id) { cell in
                        ReadingUnitView(
                            cell: cell,
                            layout: layout,
                            showsPinyin: showsPinyin,
                            showsToneColors: showsToneColors
                        )
                    }
                }
            }
        }
    }

    /// The colour of a tone, when the reader has asked for tone colours.
    ///
    /// The colours belong to the theme, so that the reading column and the
    /// practice worksheet colour a tone the same way.
    public static func toneColor(_ tone: Int) -> Color {
        WorksheetTheme.tone(tone, otherwise: WorksheetTheme.readingPinyin())
    }
}

/// One character with the punctuation that follows it, and its pinyin.
struct ReadingUnitView: View {
    let cell: WorksheetCell
    let layout: WorksheetLayout
    let showsPinyin: Bool
    let showsToneColors: Bool
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    var body: some View {
        VStack(alignment: .leading, spacing: layout.readingPinyinSpacing) {
            HStack(alignment: .bottom, spacing: 0) {
                Text(String(cell.character))
                    .font(WorksheetFonts.character(size: layout.characterFontSize))
                    .foregroundStyle(WorksheetTheme.character)
                if !cell.trailing.isEmpty {
                    Text(cell.trailing)
                        .font(WorksheetFonts.character(size: layout.characterFontSize))
                        .foregroundStyle(WorksheetTheme.character)
                }
            }

            // The pinyin sits under the character, not under the punctuation
            // that follows it. It keeps its room when it is not shown, so
            // the lines of the page stay even.
            // The syllable is written at its size: the room under the
            // character is as wide as the character or as wide as the
            // syllable, whichever is wider, so a long syllable is not
            // shrunk to fit under its character. A syllable that is still
            // wider than its room, which the layout cannot know of, is
            // brought down a little rather than cut off.
            Text(cell.pinyin)
                .font(WorksheetFonts.pinyin(size: layout.readingPinyinFontSize))
                .foregroundStyle(pinyinColor)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .frame(
                    width: layout.readingPinyinWidth(of: cell.pinyin),
                    height: layout.readingPinyinFontSize * 1.5,
                    alignment: .center
                )
                .opacity(showsPinyin && !cell.pinyin.isEmpty ? 1 : 0)
        }
        // The unit is a box of a known size: the character, the punctuation
        // written with it, and the room that sets the clause off from the one
        // that follows it. The layout wraps the reading column with these
        // sizes, so a sheet can be cut to fit the paper before it is drawn.
        .frame(
            width: layout.readingUnitWidth(trailing: cell.trailing, pinyin: cell.pinyin),
            height: layout.readingUnitHeight,
            alignment: .topLeading
        )
        // The character, the punctuation written with it and the pinyin
        // under it are one thing to a reader, and they are said as one
        // thing here.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WorksheetAccessibility.label(for: cell))
    }

    /// The colour of the pinyin: the tone colour when the reader has asked
    /// for it, and otherwise the quiet grey that leaves the character the
    /// thing the eye lands on.
    private var pinyinColor: Color {
        let quiet = WorksheetTheme.readingPinyin(highContrast: colorSchemeContrast == .increased)
        guard showsToneColors, let syllable = cell.syllable else { return quiet }
        return WorksheetTheme.tone(syllable.tone, otherwise: quiet)
    }
}

/// Lays the characters of a line out in rows, the way the words of a
/// paragraph flow.
struct ReadingFlowLayout: Layout {
    /// The space between two characters of a row.
    var unitSpacing: CGFloat
    /// The space between two rows.
    var lineSpacing: CGFloat

    private struct Row {
        var items: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, in: proposal.width ?? .infinity)
        let height = rows.reduce(0) { $0 + $1.height }
            + lineSpacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? (rows.map(\.width).max() ?? 0), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, in: bounds.width) {
            var x = bounds.minX
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(size)
                )
                x += size.width + unitSpacing
            }
            y += row.height + lineSpacing
        }
    }

    /// The rows of the line, for the width it is laid out in.
    private func arrange(_ subviews: Subviews, in width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()

        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = row.items.isEmpty ? size.width : row.width + unitSpacing + size.width
            if !row.items.isEmpty, needed > width {
                rows.append(row)
                row = Row()
            }
            row.items.append(index)
            row.width = row.items.count == 1 ? size.width : row.width + unitSpacing + size.width
            row.height = max(row.height, size.height)
        }
        if !row.items.isEmpty { rows.append(row) }
        return rows
    }
}
