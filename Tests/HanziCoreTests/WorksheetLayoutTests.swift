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

    @Test("a page can be drawn at a zoom instead of fitted to the window")
    func aPageCanBeDrawnAtAZoom() {
        let layout = WorksheetLayout(paperSize: .a4)
        let room = CGSize(width: 400, height: 300)

        // No zoom: the whole page is fitted to the room.
        #expect(layout.fitted(to: room, zoom: nil).scale == layout.scaled(toFit: room).scale)

        // A zoom is the size of the page against the paper it is printed on,
        // and the window does not hold it back: the page scrolls instead.
        #expect(layout.fitted(to: room, zoom: 1).scale == 1)
        #expect(layout.fitted(to: room, zoom: 2).scale == 2)
        #expect(layout.fitted(to: room, zoom: 2).paperSize.width * 2 > room.width)
    }

    @Test("a zoom is the size of the page against the paper")
    func aZoomIsTheSizeOfThePaper() {
        let layout = WorksheetLayout(paperSize: .letter)

        let actual = layout.fitted(toWidth: 300, zoom: 1)

        #expect(actual.paperSize.width * actual.scale == 612)
        #expect(layout.fitted(toWidth: 300, zoom: nil).scale == layout.scaled(toFit: 300).scale)
    }

    @Test("a sheet is drawn as large as the window allows")
    func aSheetIsDrawnAsLargeAsTheWindowAllows() {
        let layout = WorksheetLayout(paperSize: .a4)

        // The window is narrower than the paper is tall: the width is what
        // holds the page back.
        let narrow = layout.scaled(toFit: CGSize(width: 400, height: 3000))
        #expect(abs(narrow.scale - 400 / layout.paperSize.width) < 0.0001)

        // The window is shorter than the paper is wide: the height holds it.
        let short = layout.scaled(toFit: CGSize(width: 4000, height: 300))
        #expect(abs(short.scale - 300 / layout.paperSize.height) < 0.0001)
    }

    @Test("the pinyin under a square is never smaller than 9 pt on the paper")
    func thePinyinUnderASquareIsNeverSmallerThanNinePoints() {
        let smallest = WorksheetLayout(
            paperSize: .a4,
            characterSize: WorksheetLayout.characterSizeRange.lowerBound
        )
        #expect(smallest.characterSize * 0.26 < 9)
        #expect(smallest.onPaper.pinyinFontSize == 9)
        #expect(abs(WorksheetLayout.standard.onPaper.pinyinFontSize - 16.64) < 0.001)

        // A sheet drawn at half its size is drawn at half its pinyin: the
        // screen shows the page that is printed, smaller. A pinyin that kept
        // 9 pt whatever the size of the sheet would not fit under its square.
        let half = WorksheetLayout.standard.drawn(at: 0.5)
        #expect(abs(half.pinyinFontSize - 8.32) < 0.001)
        let smallestHalf = smallest.drawn(at: 0.5)
        #expect(abs(smallestHalf.pinyinFontSize - 4.5) < 0.001)
    }
}
