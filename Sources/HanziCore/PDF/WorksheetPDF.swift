import CoreGraphics
import CoreText
import Foundation

/// Writes a worksheet as a PDF, ready to print.
///
/// The PDF is drawn with Core Graphics rather than captured from the screen,
/// so the characters and the pinyin stay sharp at any size, and the page is
/// the paper the reader has chosen.
public enum WorksheetPDF {
    /// The size of an A4 page in points.
    public static var a4: CGSize { PaperSize.a4.size }

    /// The margin around the worksheet on the page, in points.
    public static var pageMargin: CGFloat { WorksheetLayout.standard.margin }

    /// Something went wrong writing the PDF.
    public enum Failure: Error {
        /// The PDF could not be started.
        case cannotWrite
    }

    /// Writes the worksheet as a PDF.
    ///
    /// - Parameters:
    ///   - worksheet: the worksheet to write.
    ///   - layout: the layout of the worksheet on the paper.
    ///   - title: the name of the text, written at the head of the page.
    public static func data(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        title: String? = nil,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> Data {
        try data(
            for: [WorksheetPage(id: 0, title: title ?? "", worksheet: worksheet)],
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
    }

    /// Writes the sheets of a text as a PDF: a page of the PDF for every
    /// sheet of the text.
    public static func data(
        for pages: [WorksheetPage],
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> Data {
        let paper = layout.onPaper
        let pageSize = paper.paperSize.size
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData) else { throw Failure.cannotWrite }
        var box = CGRect(origin: .zero, size: pageSize)
        guard let context = CGContext(consumer: consumer, mediaBox: &box, nil) else {
            throw Failure.cannotWrite
        }

        let renderer = PageRenderer(
            context: context,
            layout: paper,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
        for page in pages {
            renderer.draw(page: page)
        }
        context.closePDF()
        return data as Data
    }
}

/// Draws the rows of a worksheet over as many pages as they need.
private final class PageRenderer {
    private let context: CGContext
    private let layout: WorksheetLayout
    /// Whether the pinyin is written under the characters.
    private let showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    private let showsToneColors: Bool
    /// How far down the page the next row is drawn, measured from the top
    /// margin of the page.
    private var cursor: CGFloat = 0

    init(
        context: CGContext,
        layout: WorksheetLayout,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) {
        self.context = context
        self.layout = layout
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
    }

    /// Draws one sheet of the text, over as many pages of the PDF as its rows
    /// need.
    ///
    /// The rows of a sheet that the paginator has cut fit on one page; a
    /// worksheet that was built without being cut runs over as many pages as
    /// it takes.
    func draw(page: WorksheetPage) {
        var rows = page.worksheet.groups.flatMap(\.rows)
        var heading = page.title

        while !rows.isEmpty {
            let room = layout.rowsHeight(heading: !heading.isEmpty)
            var taken = 0
            var used: CGFloat = 0
            while taken < rows.count, used + layout.rowHeight <= room + 0.01 {
                used += layout.rowHeight
                taken += 1
            }
            // A row that is taller than the room still gets a page of its own.
            if taken == 0 { taken = 1 }

            startPage(heading: heading)
            for row in rows.prefix(taken) { draw(row: row) }
            endPage()

            rows.removeFirst(taken)
            heading = ""
        }
    }

    /// Draws one row of characters, with the pinyin written under them.
    private func draw(row: WorksheetRow) {
        let top = layout.margin + cursor
        let left = layout.margin

        // The cells themselves, and the punctuation written after the cell
        // of the character it follows.
        var x = left
        for cell in row.cells {
            let rect = CGRect(
                x: x,
                y: layout.paperSize.height - top - layout.cellHeight,
                width: layout.cellWidth,
                height: layout.cellHeight
            )
            drawCell(rect)
            draw(
                text: String(cell.character),
                in: rect,
                font: font(name: WorksheetFonts.characterFontName, size: layout.characterFontSize),
                color: WorksheetTheme.character.drawingColor
            )
            if !cell.trailing.isEmpty {
                draw(
                    text: cell.trailing,
                    in: CGRect(
                        x: rect.maxX,
                        y: rect.minY,
                        width: layout.punctuationWidth,
                        height: layout.cellHeight * 0.6
                    ),
                    font: font(name: WorksheetFonts.characterFontName, size: layout.characterFontSize),
                    color: WorksheetTheme.character.drawingColor,
                    atLeft: true
                )
                x += layout.punctuationWidth
            }
            x += layout.cellWidth
        }

        // The pinyin, one under each cell. The room it needs is kept when
        // it is not written, so that the page is cut the same way as the
        // sheet on the screen.
        if showsPinyin {
            x = left
            for cell in row.cells {
                draw(
                    text: cell.pinyin,
                    in: CGRect(
                        x: x,
                        y: layout.paperSize.height - top - layout.cellHeight - layout.pinyinHeight,
                        width: layout.cellWidth,
                        height: layout.pinyinHeight
                    ),
                    font: font(name: WorksheetFonts.pinyinFontName, size: layout.pinyinFontSize),
                    color: pinyinColor(of: cell)
                )
                x += layout.cellWidth + (cell.trailing.isEmpty ? 0 : layout.punctuationWidth)
            }
        }

        cursor += layout.rowHeight
    }

    /// The colour of the pinyin on the page: the colour of its tone when
    /// the reader has asked for tone colours, and otherwise the quiet grey
    /// the sheet on the screen writes it in.
    private func pinyinColor(of cell: WorksheetCell) -> CGColor {
        guard showsToneColors, let syllable = cell.syllable else {
            return WorksheetTheme.pinyin.drawingColor
        }
        return WorksheetTheme.tone(syllable.tone, otherwise: WorksheetTheme.pinyin).drawingColor
    }

    /// Starts a page, writes its heading, and puts the cursor under it.
    private func startPage(heading: String) {
        context.beginPDFPage(nil)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: layout.paperSize.size))
        cursor = 0

        if !heading.isEmpty {
            // The heading sits where the sheet on the screen carries it, so
            // that the page and the sheet are the same page.
            draw(
                text: heading,
                in: CGRect(
                    x: layout.margin,
                    y: layout.paperSize.height - layout.margin - layout.headingLineHeight,
                    width: layout.printableWidth,
                    height: layout.headingLineHeight
                ),
                font: CTFontCreateUIFontForLanguage(.emphasizedSystem, layout.headingFontSize, nil)
                    ?? CTFontCreateWithName("Helvetica" as CFString, layout.headingFontSize, nil),
                color: WorksheetTheme.character.drawingColor.copy(alpha: 0.8)
                    ?? WorksheetTheme.character.drawingColor,
                atLeft: true
            )
            cursor = layout.headingHeight
        }
    }

    /// Ends the page that is being drawn.
    private func endPage() {
        context.endPDFPage()
    }

    /// Draws one 田字格 cell: a square with a dashed cross.
    private func drawCell(_ rect: CGRect) {
        guard layout.showsGridLines else { return }
        context.setStrokeColor(WorksheetTheme.grid().drawingColor)
        context.setLineWidth(1)
        context.stroke(rect.insetBy(dx: 0.5, dy: 0.5))

        context.saveGState()
        context.setStrokeColor(WorksheetTheme.grid().drawingColor.copy(alpha: 0.45)!)
        context.setLineWidth(0.5)
        context.setLineDash(phase: 0, lengths: [2, 2])
        context.move(to: CGPoint(x: rect.midX, y: rect.minY))
        context.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        context.move(to: CGPoint(x: rect.minX, y: rect.midY))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        context.strokePath()
        context.restoreGState()
    }

    /// Draws a line of text in a rectangle.
    private func draw(
        text: String,
        in rect: CGRect,
        font: CTFont,
        color: CGColor,
        atLeft: Bool = false
    ) {
        guard !text.isEmpty else { return }
        let attributed = NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ])
        let line = CTLineCreateWithAttributedString(attributed)
        let bounds = CTLineGetBoundsWithOptions(line, [])
        context.textPosition = CGPoint(
            x: atLeft ? rect.minX : rect.midX - bounds.width / 2,
            y: rect.midY - bounds.height / 2 - bounds.minY
        )
        CTLineDraw(line, context)
    }

    /// A face by name, or the system face when the name is empty or the
    /// system does not have it.
    private func font(name: String?, size: CGFloat) -> CTFont {
        if let name, WorksheetFonts.hasFont(name) {
            return CTFontCreateWithName(name as CFString, size, nil)
        }
        return CTFontCreateUIFontForLanguage(.system, size, nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
    }
}
