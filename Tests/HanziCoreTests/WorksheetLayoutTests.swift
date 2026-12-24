import CoreGraphics
import Testing
@testable import HanziCore

/// The layout is the one place that knows how a worksheet fits the paper it
/// is printed on.
@Suite("The worksheet layout")
struct WorksheetLayoutTests {
    @Test("the paper has the size of its name")
    func thePaperHasItsSize() {
        #expect(PaperSize.a4.size.width == 595.28)
        #expect(PaperSize.a4.size.height == 841.89)
        #expect(PaperSize.letter.size.width == 612)
        #expect(PaperSize.letter.size.height == 792)
        #expect(PaperSize.a5.size.width == 419.53)
        #expect(PaperSize.legal.size.height == 1008)
    }

    @Test("the grid fits across the paper")
    func theGridFitsAcrossThePaper() {
        #expect(WorksheetLayout(paperSize: .a4).cellsPerRow == 8)
        #expect(WorksheetLayout(paperSize: .letter).cellsPerRow == 8)
        #expect(WorksheetLayout(paperSize: .a5).cellsPerRow == 5)
    }

    @Test("a smaller character fits more across")
    func aSmallerCharacterFitsMoreAcross() {
        #expect(WorksheetLayout(paperSize: .a4, characterSize: 32).cellsPerRow == 16)
        #expect(WorksheetLayout(paperSize: .a4, characterSize: 80).cellsPerRow == 6)
    }

    @Test("the rows fit down the paper")
    func theRowsFitDownThePaper() {
        let layout = WorksheetLayout(paperSize: .a4)

        #expect(layout.rowsPerPage == 7)
        #expect(CGFloat(layout.rowsPerPage) * layout.rowHeight <= layout.printableHeight)
    }

    @Test("the layout can be drawn smaller on the screen")
    func theLayoutCanBeDrawnSmaller() {
        let layout = WorksheetLayout(paperSize: .a4)

        let small = layout.scaled(toFit: 300.0)

        #expect(small.cellWidth < layout.cellWidth)
        #expect(small.cellsPerRow == layout.cellsPerRow)
    }

    @Test("the rows have room between them")
    func theRowsHaveRoomBetweenThem() {
        let layout = WorksheetLayout.standard

        // The pinyin of a row belongs to the characters above it: the gap
        // down to the next row is bigger than the line of pinyin itself.
        #expect(layout.rowSpacing >= 12)
    }

    @Test("the whole sheet can be drawn to fit a window")
    func theSheetCanBeDrawnToFitAWindow() {
        let layout = WorksheetLayout(paperSize: .a4)

        let small = layout.scaled(toFit: CGSize(width: 400, height: 300))

        #expect(small.paperSize.width * small.scale <= 400)
        #expect(small.paperSize.height * small.scale <= 300)
        #expect(small.cellsPerRow == layout.cellsPerRow)
    }

    @Test("a sheet is never drawn larger than the paper")
    func aSheetIsNeverDrawnLarger() {
        let layout = WorksheetLayout(paperSize: .a4)

        #expect(layout.scaled(toFit: CGSize(width: 4000, height: 4000)).scale == 1)
    }
}
