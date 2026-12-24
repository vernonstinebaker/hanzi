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
    ///   - title: the name of the text, written in the margin of the page.
    public static func data(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        title: String? = nil
    ) throws -> Data {
        let paper = layout.onPaper
        let pageSize = paper.paperSize.size
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData) else { throw Failure.cannotWrite }
        var box = CGRect(origin: .zero, size: pageSize)
        guard let context = CGContext(consumer: consumer, mediaBox: &box, nil) else {
            throw Failure.cannotWrite
        }

        let renderer = PageRenderer(context: context, layout: paper, title: title)
        for group in worksheet.groups {
            for row in group.rows {
                renderer.draw(row: row)
            }
        }
        renderer.endPage()
        context.closePDF()
        return data as Data
    }
}

/// Draws the rows of a worksheet over as many pages as they need.
private final class PageRenderer {
    private let context: CGContext
    private let layout: WorksheetLayout
    private let title: String?
    /// How far down the page the next row is drawn, measured from the top.
    private var cursor: CGFloat = 0
    /// Whether a page has been started.
    private var pageStarted = false

    init(context: CGContext, layout: WorksheetLayout, title: String?) {
        self.context = context
        self.layout = layout
        self.title = title
    }

    /// Draws one row of characters, with the pinyin written under them.
    func draw(row: WorksheetRow) {
        let rowHeight = layout.characterSize + layout.pinyinHeight + layout.rowSpacing
        if cursor + rowHeight > layout.paperSize.height - layout.margin * 2 {
            endPage()
        }
        if !pageStarted { startPage() }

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

        // The pinyin, one under each cell.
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
                color: WorksheetTheme.pinyin.drawingColor
            )
            x += layout.cellWidth + (cell.trailing.isEmpty ? 0 : layout.punctuationWidth)
        }

        cursor += rowHeight
    }

    /// Starts a page and puts the cursor at the top of it.
    private func startPage() {
        context.beginPDFPage(nil)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: layout.paperSize.size))
        if let title {
            // The name of the text sits in the margin above the grid.
            draw(
                text: title,
                in: CGRect(
                    x: layout.margin,
                    y: layout.paperSize.height - layout.margin + 6,
                    width: layout.printableWidth,
                    height: layout.margin - 10
                ),
                font: font(name: nil, size: 11),
                color: CGColor(gray: 0.45, alpha: 1),
                atLeft: true
            )
        }
        pageStarted = true
        cursor = 0
    }

    /// Ends the page that is being drawn.
    func endPage() {
        guard pageStarted else { return }
        context.endPDFPage()
        pageStarted = false
    }

    /// Draws one 田字格 cell: a square with a dashed cross.
    private func drawCell(_ rect: CGRect) {
        guard layout.showsGridLines else { return }
        context.setStrokeColor(WorksheetTheme.grid.drawingColor)
        context.setLineWidth(1)
        context.stroke(rect.insetBy(dx: 0.5, dy: 0.5))

        context.saveGState()
        context.setStrokeColor(WorksheetTheme.grid.drawingColor.copy(alpha: 0.45)!)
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
