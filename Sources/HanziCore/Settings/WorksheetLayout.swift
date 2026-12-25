import CoreGraphics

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
    public var pinyinFontSize: CGFloat { max(9, characterSize * 0.26 * scale) }

    /// The size of the pinyin under a character of the reading column.
    public var readingPinyinFontSize: CGFloat { characterFontSize * 0.38 }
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
    public var readingClauseSpacing: CGFloat { characterFontSize * 0.32 }
    /// The width of the reading column.
    public var readingColumnWidth: CGFloat { min(printableWidth, 720) * scale }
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
    public var rowsPerPage: Int {
        max(1, Int((printableHeight / rowHeight).rounded(.down)))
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
