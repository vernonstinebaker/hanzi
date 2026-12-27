import CoreGraphics
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// How a worksheet is laid out on the paper it is printed on.
///
/// The layout is the one place that knows how big a character is, how many
/// of them fit across the paper, and how many rows of them fit down it. The
/// screen and the PDF both draw from it, so the page on the screen is the
/// page that comes out of the printer.
public struct WorksheetLayout: Sendable, Equatable {
    /// The paper the worksheet is printed on.
    public var paperSize: PaperSize
    /// The size of one character cell on the paper, in points.
    public var characterSize: CGFloat
    /// Whether the lines of the cells are drawn.
    public var showsGridLines: Bool
    /// How much smaller than the paper the layout is drawn on the screen.
    public var scale: CGFloat

    /// The layout a reader starts with.
    public static let standard = WorksheetLayout()

    /// The sizes a character may be set at.
    public static let characterSizeRange: ClosedRange<CGFloat> = 32...80

    public init(
        paperSize: PaperSize = .a4,
        characterSize: CGFloat = 64,
        showsGridLines: Bool = true,
        scale: CGFloat = 1
    ) {
        self.paperSize = paperSize
        self.characterSize = characterSize
        self.showsGridLines = showsGridLines
        self.scale = scale
    }

    /// The margin around the worksheet on the page, in points.
    public var margin: CGFloat { 36 }

    /// The width the cells may fill.
    public var printableWidth: CGFloat { paperSize.width - margin * 2 }
    /// The height the rows may fill.
    public var printableHeight: CGFloat { paperSize.height - margin * 2 }

    /// The width of one cell, as drawn.
    public var cellWidth: CGFloat { characterSize * scale }
    /// The height of one cell, as drawn.
    public var cellHeight: CGFloat { characterSize * scale }
    /// The height of the pinyin line under a row, as drawn.
    public var pinyinHeight: CGFloat { characterSize * 0.435 * scale }
    /// The space left between two rows on the paper, in points.
    ///
    /// It is wider than the pinyin line under a row, so that the pinyin
    /// belongs to the characters above it and not to the row below.
    public var rowGap: CGFloat { 14 }
    /// The space left between two rows, as drawn.
    public var rowSpacing: CGFloat { rowGap * scale }
    /// The size of the character in its cell, as drawn.
    public var characterFontSize: CGFloat { characterSize * 0.6 * scale }
    /// The size of the pinyin, as drawn.
    ///
    /// The pinyin is a quarter of the square it is written under, and never
    /// smaller than 9 pt on the paper: under the smallest square there is,
    /// a quarter of it would be 8 pt, which is too small to read, and 9 pt
    /// is as much as that square can hold. A sheet drawn smaller on the
    /// screen is drawn at its paper size
    /// and scaled, floor and all: a pinyin that kept 9 pt whatever the size
    /// of the sheet would not fit under its square.
    public var pinyinFontSize: CGFloat { max(9, characterSize * 0.26) * scale }

    /// The size of the pinyin under a character of the reading column.
    ///
    /// It is a little under two fifths of the character, and never smaller
    /// than 11 pt on the paper: under the smallest character there is, two
    /// fifths of it would be 7 pt, which is too small to be the point of the
    /// app. A page drawn smaller on the screen is drawn at its paper size
    /// and scaled, floor and all.
    public var readingPinyinFontSize: CGFloat { max(11 * scale, characterFontSize * 0.38) }
    /// The space between a character and its own pinyin.
    public var readingPinyinSpacing: CGFloat { characterFontSize * 0.06 }
    /// The space between two characters of a line.
    public var readingSpacing: CGFloat { characterFontSize * 0.14 }
    /// The space between two lines of the reading column.
    ///
    /// It is far larger than the space between a character and its own
    /// pinyin, so the eye pairs each syllable with the character above it.
    public var readingLineSpacing: CGFloat { characterFontSize * 0.7 }
    /// The room after a clause, so that the eye reads the clauses of a line.
    public var readingClauseSpacing: CGFloat { characterFontSize * 0.18 }
    /// The width the reading column is wrapped at, on the paper.
    public var readingColumnWidthOnPaper: CGFloat { min(printableWidth, 720) }
    /// The width of the reading column.
    public var readingColumnWidth: CGFloat { readingColumnWidthOnPaper * scale }

    /// The width of one unit of the reading column: the character, the
    /// punctuation written with it, the room that sets a clause off, and
    /// the pinyin written under it.
    ///
    /// A Chinese character and a Chinese punctuation mark are both a square
    /// of the size they are drawn at, so their width is known without
    /// measuring: the reading column wraps exactly where the layout says it
    /// does. A syllable is not a square: a long one is wider than the
    /// character it belongs to, and the unit is as wide as the wider of the
    /// two, so that the syllable is written at its size and not shrunk to
    /// fit under its character.
    public func readingUnitWidth(trailing: String, pinyin: String = "") -> CGFloat {
        let written = characterFontSize * (1 + CGFloat(trailing.count))
            + (trailing.isEmpty ? 0 : readingClauseSpacing)
        return max(written, readingPinyinWidth(of: pinyin))
    }

    /// The width the pinyin under a character is written in: the width of
    /// the character, or the width of the syllable when the syllable is
    /// wider.
    public func readingPinyinWidth(of pinyin: String) -> CGFloat {
        max(characterFontSize, readingPinyinFontSize * Self.pinyinWidth(inLetters: pinyin.count))
    }

    /// How wide a syllable of that many letters is, as a multiple of the
    /// size it is drawn at.
    ///
    /// The syllables were measured in the rounded face of the system: five
    /// letters are 2.74 of the size at most and six are 3.24 at most, and
    /// the widest letter is 0.643. The width is a little more than that for
    /// every letter, so that a syllable is written at its size and not
    /// shrunk to fit.
    public static func pinyinWidth(inLetters letters: Int) -> CGFloat {
        letters <= 0 ? 0 : 0.22 + 0.51 * CGFloat(letters)
    }

    /// The height of one unit of the reading column: the character and the
    /// pinyin under it.
    public var readingUnitHeight: CGFloat {
        WorksheetFonts.characterLineHeight(for: characterFontSize)
            + readingPinyinSpacing
            + readingPinyinFontSize * 1.5
    }

    /// The rows the reading column makes of the cells of one line.
    ///
    /// This is the wrapping the reading view does, done here so that a sheet
    /// can be cut to fit the paper before it is drawn.
    public func readingRows(of cells: [WorksheetCell]) -> [[WorksheetCell]] {
        var rows: [[WorksheetCell]] = []
        var row: [WorksheetCell] = []
        var width: CGFloat = 0

        for cell in cells {
            let unit = readingUnitWidth(trailing: cell.trailing, pinyin: cell.pinyin)
            let needed = row.isEmpty ? unit : width + readingSpacing + unit
            // A hair narrower than the column, so that a row the layout has
            // already wrapped is never wrapped again by the view.
            if !row.isEmpty, needed > readingColumnWidthOnPaper - 0.5 {
                rows.append(row)
                row = []
                width = 0
            }
            width = row.isEmpty ? unit : width + readingSpacing + unit
            row.append(cell)
        }
        if !row.isEmpty { rows.append(row) }

        // A line that ends with a single character on a row of its own is
        // balanced: the character is given company from the row above, so
        // that the end of a line is not one mark standing alone.
        if rows.count >= 2, let last = rows.last, last.count < 3 {
            let above = rows.count - 2
            let moved = (rows[above].count - last.count) / 2
            if moved > 0 {
                rows[above + 1] = Array(rows[above].suffix(moved)) + last
                rows[above].removeLast(moved)
            }
        }
        return rows
    }

    /// The height the text of a sheet takes when it is read, on the paper.
    ///
    /// The lines of a sheet are the rows the reading column has already been
    /// wrapped into, so the height is the rows and the space between them.
    public func readingHeight(of worksheet: Worksheet) -> CGFloat {
        let rows = worksheet.lines.count
        guard rows > 0 else { return 0 }
        return CGFloat(rows) * readingUnitHeight + CGFloat(rows - 1) * readingLineSpacing
    }

    /// The size of the heading of a page, on the paper.
    public var headingFontSize: CGFloat { 17 }
    /// The room between the heading of a page and the first row under it.
    public var headingGap: CGFloat { 22 }
    /// The height of the line of a heading, on the paper.
    public var headingLineHeight: CGFloat { headingFontSize * 1.2 }
    /// The room a heading takes above the first row of a sheet, on the paper.
    public var headingHeight: CGFloat { margin + headingLineHeight + headingGap }

    /// The room a sheet takes around its text when the text on it is read:
    /// the margins of the sheet, and the heading it may carry.
    ///
    /// A heading is written below the margin of the sheet and takes the room
    /// of that margin with it, so a sheet that carries a heading has one
    /// margin at its top and not two.
    public func readingSheetRoom(isTitled: Bool) -> CGFloat {
        margin + (isTitled ? headingHeight : margin)
    }

    /// The width a punctuation mark takes after the cell of its character.
    public var punctuationWidth: CGFloat { characterFontSize * 0.5 }

    /// How many cells fit on a row of the paper.
    public var cellsPerRow: Int {
        max(1, Int((printableWidth / characterSize).rounded(.down)))
    }

    /// The height of one row, with the pinyin under it, on the paper.
    public var rowHeight: CGFloat {
        characterSize + characterSize * 0.435 + rowGap
    }

    /// How many rows fit on a page of the paper.
    public var rowsPerPage: Int { rowsFitting(heading: false) }

    /// How many rows fit on a page that carries a heading.
    public var rowsPerPageAfterHeading: Int { rowsFitting(heading: true) }

    /// The room the rows have on a sheet, under the heading it may carry.
    public func rowsHeight(heading: Bool) -> CGFloat {
        printableHeight - (heading ? headingHeight : 0)
    }

    private func rowsFitting(heading: Bool) -> Int {
        max(1, Int((rowsHeight(heading: heading) / rowHeight).rounded(.down)))
    }

    /// The layout as it is drawn at a scale.
    ///
    /// The paper is not changed: only the size the page is drawn at on the
    /// screen is.
    public func drawn(at scale: CGFloat) -> WorksheetLayout {
        var layout = self
        layout.scale = scale
        return layout
    }

    /// The layout as it is printed, with nothing scaled down.
    public var onPaper: WorksheetLayout {
        var layout = self
        layout.scale = 1
        return layout
    }

    /// The layout as it is drawn in a room: fitted to the room, or at the
    /// zoom the reader has chosen.
    ///
    /// A zoom is the size of the page against the paper it is printed on, so
    /// `1` is the page as it comes out of the printer, and a zoom is never
    /// held back by the size of the window: the page scrolls instead.
    public func fitted(to room: CGSize, zoom: CGFloat?) -> WorksheetLayout {
        guard let zoom else { return scaled(toFit: room) }
        var layout = self
        layout.scale = zoom
        return layout
    }

    /// The layout as it is drawn across a width: fitted to the width, or at
    /// the zoom the reader has chosen.
    public func fitted(toWidth width: CGFloat, zoom: CGFloat?) -> WorksheetLayout {
        guard let zoom else { return scaled(toFit: width) }
        var layout = self
        layout.scale = zoom
        return layout
    }

    /// The smallest a sheet is drawn on the screen.
    private static let smallestScale: CGFloat = 0.2

    /// The layout drawn to fit a width on the screen.
    ///
    /// The layout keeps the same number of cells on a row: the page is drawn
    /// smaller, not with more of it.
    public func scaled(toFit width: CGFloat) -> WorksheetLayout {
        var layout = self
        layout.scale = min(1, max(Self.smallestScale, width / paperSize.width))
        return layout
    }

    /// The layout drawn to fit a size on the screen: the whole sheet is seen.
    ///
    /// The sheet keeps the shape of the paper, so a page that is turned to
    /// is seen whole, with the canvas around it.
    public func scaled(toFit size: CGSize) -> WorksheetLayout {
        var layout = self
        layout.scale = min(
            1,
            max(
                Self.smallestScale,
                min(size.width / paperSize.width, size.height / paperSize.height)
            )
        )
        return layout
    }
}
