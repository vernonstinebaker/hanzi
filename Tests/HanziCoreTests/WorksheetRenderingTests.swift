import CoreGraphics
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
@testable import HanziCore

@Suite("Worksheet rendering")
@MainActor
struct WorksheetRenderingTests {
    // MARK: - Colours

    @Test("the grid is the pale green of a printed worksheet")
    func gridIsPaleGreen() {
        let (r, g, b) = components(WorksheetTheme.grid())

        #expect(g > r)
        #expect(g > b)
        #expect(r > 0.6)
        #expect(g > 0.75)
    }

    @Test("the character face is the brush face a printed worksheet uses")
    func characterFace() {
        #expect(WorksheetFonts.characterFontName == "Kaiti SC")
    }

    @Test("the pinyin is written in the rounded face of the system")
    func pinyinFace() {
        #expect(WorksheetFonts.pinyinFontName == "SFProRounded-Medium")
    }

    #if os(macOS)
    @Test("the faces of a printed worksheet are installed")
    func facesAreInstalled() {
        #expect(WorksheetFonts.hasFont(WorksheetFonts.characterFontName))
        #expect(WorksheetFonts.hasFont(WorksheetFonts.pinyinFontName))
    }
    #endif

    // MARK: - The cell

    @Test("a cell draws a border and the dashed cross of a 田字格")
    func cellDrawsTheGrid() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let bitmap = render(WorksheetCellView(cell: cell).frame(width: Double(WorksheetLayout.standard.cellWidth), height: WorksheetLayout.standard.cellHeight))
        let side = Double(WorksheetLayout.standard.cellWidth)
        let middle = side / 2

        // The border runs along the edges of the cell.
        #expect(bitmap.hasGreen(in: Rect(x: 0, y: 0, width: 3, height: 3)))
        #expect(bitmap.hasGreen(in: Rect(x: side - 3, y: 0, width: 3, height: 3)))

        // The cross runs through the middle of the cell.
        #expect(bitmap.hasGreen(in: Rect(x: middle - 3, y: 2, width: 7, height: 6)))
        #expect(bitmap.hasGreen(in: Rect(x: 2, y: middle - 3, width: 6, height: 7)))

        // The corners of the cell are left plain.
        #expect(!bitmap.hasGreen(in: Rect(x: 6, y: 6, width: 6, height: 6)))
    }

    @Test("a blank practice cell draws the grid and nothing else")
    func blankCellDrawsOnlyTheGrid() {
        let bitmap = render(WorksheetCellView(cell: nil).frame(width: Double(WorksheetLayout.standard.cellWidth), height: WorksheetLayout.standard.cellHeight))

        #expect(bitmap.hasGreen(in: Rect(x: 0, y: 0, width: 3, height: 3)))
        #expect(!bitmap.hasGreen(in: Rect(x: 6, y: 6, width: 6, height: 6)))
        #expect(!bitmap.hasInkAnywhere())
    }

    @Test("the character is written in the middle of the cell")
    func characterIsInTheCell() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let bitmap = render(WorksheetCellView(cell: cell).frame(width: Double(WorksheetLayout.standard.cellWidth), height: WorksheetLayout.standard.cellHeight))
        let side = Double(WorksheetLayout.standard.cellWidth)

        #expect(bitmap.hasInk(in: Rect(x: side / 2 - 10, y: side / 2 - 10, width: 20, height: 20)))
    }

    @Test("the grid lines can be left out")
    func theGridLinesCanBeLeftOut() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let layout = WorksheetLayout(showsGridLines: false)
        let bitmap = render(WorksheetCellView(cell: cell, layout: layout).frame(
            width: Double(layout.cellWidth),
            height: layout.cellHeight
        ))

        // No line of the grid is drawn, but the character is still written.
        #expect(!bitmap.hasGreen(in: Rect(x: 0, y: 0, width: Double(layout.cellWidth), height: Double(layout.cellHeight))))
        #expect(bitmap.hasInkAnywhere())
    }

    @Test("the character size sets the size of the cell")
    func theCharacterSizeSetsTheSizeOfTheCell() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")

        let small = render(WorksheetCellView(cell: cell, layout: WorksheetLayout(characterSize: 32)))
        let large = render(WorksheetCellView(cell: cell, layout: WorksheetLayout(characterSize: 80)))

        #expect(Double(small.width) / Double(small.scale) == 32)
        #expect(Double(large.width) / Double(large.scale) == 80)
    }

    @Test("a row has no empty cell at the end")
    func aRowHasNoEmptyCell() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let row = WorksheetRow(id: 0, cells: [cell])
        let layout = WorksheetLayout.standard

        let bitmap = render(WorksheetRowView(row: row, layout: layout))

        #expect(Double(bitmap.width) / Double(bitmap.scale) == Double(layout.cellWidth))
    }

    @Test("the pinyin of a worksheet row is coloured by its tone when the reader asks")
    func theWorksheetPinyinIsColouredByItsTone() {
        let row = WorksheetRow(id: 0, cells: [toneCell])
        let whole = { (bitmap: Bitmap) in
            Rect(x: 0, y: 0, width: Double(bitmap.width) / Double(bitmap.scale), height: Double(bitmap.height) / Double(bitmap.scale))
        }

        let coloured = render(WorksheetRowView(row: row, showsToneColors: true))
        let plain = render(WorksheetRowView(row: row))

        // The first tone is red: the pinyin is written in it when the reader
        // has asked for tone colours, and in the quiet grey when they have not.
        #expect(coloured.hasRed(in: whole(coloured)))
        #expect(!plain.hasRed(in: whole(plain)))
    }

    @Test("a worksheet row can leave the pinyin out, and keeps the room for it")
    func aWorksheetRowCanLeaveThePinyinOut() throws {
        let row = WorksheetRow(id: 0, cells: [toneCell])

        let withPinyin = render(WorksheetRowView(row: row))
        let without = render(WorksheetRowView(row: row, showsPinyin: false))

        // The rows do not move when the pinyin is left out: the room it
        // needs is kept, so the sheet is cut the same way.
        #expect(withPinyin.height == without.height)

        // The pinyin is written under the cell when it is shown…
        let cellBottom = try #require(without.borderEdges().last)
        let writtenUnderTheCell = { (bitmap: Bitmap) in
            bitmap.inkBands().filter { $0.top >= cellBottom - 1 }
        }
        #expect(!writtenUnderTheCell(withPinyin).isEmpty)

        // …and nothing is written there when it is left out.
        #expect(writtenUnderTheCell(without).isEmpty)
    }

    @Test("the worksheet ends with the last character")
    func theWorksheetEndsWithTheLastCharacter() {
        let sheet = WorksheetBuilder().buildUngrouped(from: "天下")
        let layout = WorksheetLayout.standard

        let bitmap = render(WorksheetView(worksheet: sheet, layout: layout))
        let height = Double(bitmap.height) / Double(bitmap.scale)

        // One row of cells, its pinyin, and the margin below it. No blank
        // rows of practice squares at the end.
        #expect(abs(height - (layout.rowHeight + layout.margin)) < 1)
    }

    @Test("the reading text draws no squares")
    func theReadingTextDrawsNoSquares() {
        // The page a reader reads is the text itself: the characters and
        // their pinyin, with no grid around them.
        let sheet = WorksheetBuilder().buildUngrouped(from: "天下田鸟")
        let layout = WorksheetLayout.standard
        let view = ReadingTextView(
            worksheet: sheet,
            layout: layout,
            showsPinyin: true,
            showsToneColors: false
        )
        .frame(width: layout.readingColumnWidth, alignment: .leading)
        .padding(20)
        .background(WorksheetTheme.paper)

        let bitmap = render(view)

        #expect(!bitmap.hasGreen(in: Rect(x: 0, y: 0, width: Double(bitmap.width) / Double(bitmap.scale), height: Double(bitmap.height) / Double(bitmap.scale))))
        #expect(bitmap.hasInkAnywhere())
    }


    // MARK: - The sheet

    @Test("a worksheet page is the whole sheet of paper, not a strip of it")
    func aWorksheetPageIsASheetOfPaper() throws {
        let page = WorksheetPage(
            id: 0,
            title: "第1章",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )
        let layout = WorksheetLayout.standard
        let bitmap = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay(showsGrid: true)))

        let sheet = try #require(bitmap.paperBounds())

        // Two characters would fill a strip: the worksheet is the whole
        // sheet, because the sheet is what is printed.
        #expect(abs(sheet.width - layout.paperSize.width) < 3)
        #expect(sheet.height >= layout.paperSize.height - 3)
    }

    @Test("a page to read is a whole sheet of paper")
    func aReadingPageIsAWholeSheetOfPaper() throws {
        let page = WorksheetPage(
            id: 0,
            title: "",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )
        let layout = WorksheetLayout.standard
        let bitmap = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay()))

        let sheet = try #require(bitmap.paperBounds())

        // Two characters would fill a strip, and the page is the whole
        // sheet all the same: a page is a sheet of paper, like a page of a
        // notebook.
        #expect(abs(sheet.width - layout.paperSize.width) < 3)
        #expect(sheet.height >= layout.paperSize.height - 3)

        // The text is at the top of the sheet, and the room under it is
        // paper: the lower half of the sheet carries no ink at all.
        let under = Rect(
            x: sheet.x,
            y: sheet.y + sheet.height / 2,
            width: sheet.width,
            height: sheet.height / 2 - 8
        )
        #expect(!bitmap.hasInk(in: under))
        #expect(bitmap.isPaper(x: sheet.x + sheet.width / 2, y: sheet.y + sheet.height * 0.8))
    }

    @Test("the corners of the sheet are rounded")
    func theCornersOfTheSheetAreRounded() throws {
        let page = WorksheetPage(
            id: 0,
            title: "",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )
        let bitmap = render(WorksheetPageView(page: page, layout: .standard, display: PageDisplay()))

        let sheet = try #require(bitmap.paperBounds())

        // The very corner of the sheet is cut away.
        #expect(!bitmap.isPaper(x: sheet.x + 0.5, y: sheet.y + 0.5))
        // A little way in, the paper is there.
        #expect(bitmap.isPaper(x: sheet.x + 20, y: sheet.y + 20))
    }

    @Test("the sheet leaves a margin above the text")
    func theSheetLeavesAMarginAboveTheText() throws {
        let page = WorksheetPage(
            id: 0,
            title: "",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )
        let layout = WorksheetLayout.standard
        let bitmap = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay(showsGrid: true)))
        let sheet = try #require(bitmap.paperBounds())

        // Nothing is written in the margin at the top of the sheet.
        let top = Rect(x: sheet.x, y: sheet.y, width: sheet.width, height: layout.margin - 6)
        #expect(!bitmap.hasInk(in: top))
        #expect(!bitmap.hasGreen(in: top))
    }

    @Test("the text of a short page starts at the left margin")
    func theTextStartsAtTheLeftMargin() throws {
        let page = WorksheetPage(
            id: 0,
            title: "",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )
        let layout = WorksheetLayout.standard
        let bitmap = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay(showsGrid: true)))
        let sheet = try #require(bitmap.paperBounds())

        // The margin at the left of the sheet is left plain…
        let margin = Rect(x: sheet.x, y: sheet.y, width: layout.margin - 6, height: sheet.height)
        #expect(!bitmap.hasGreen(in: margin))
        #expect(!bitmap.hasInk(in: margin))

        // …and the first square starts where the margin ends.
        let firstSquare = Rect(x: sheet.x + layout.margin - 2, y: sheet.y, width: 8, height: sheet.height)
        #expect(bitmap.hasGreen(in: firstSquare))
    }

    @Test("the paper is the warm off-white of a book")
    func thePaperIsWarmOffWhite() {
        let (r, g, b) = components(WorksheetTheme.paper)

        // The colour is a token of the design: `#FAF8F5`, to the digit.
        #expect(abs(r - 250.0 / 255) < 0.002)
        #expect(abs(g - 248.0 / 255) < 0.002)
        #expect(abs(b - 245.0 / 255) < 0.002)
    }

    @Test("the lines of the grid are quiet against the paper")
    func theGridIsQuiet() {
        let (r, g, b) = components(WorksheetTheme.grid())
        let paper = components(WorksheetTheme.paper)

        // The border of a square sits close to the paper it is drawn on: the
        // squares are there to write in, not to shout.
        #expect(abs(r - paper.r) < 0.19)
        #expect(abs(g - paper.g) < 0.12)
        #expect(abs(b - paper.b) < 0.19)
    }

    @Test("the canvas of the light appearance is a shade darker than the paper")
    func theCanvasIsDarkerThanThePaper() {
        let canvas = components(WorksheetTheme.canvasLight)
        let paper = components(WorksheetTheme.paper)

        // The sheet stands out from the canvas it lies on…
        #expect(canvas.r < paper.r)
        #expect(canvas.g < paper.g)
        #expect(canvas.b < paper.b)
        // …and the canvas is still a light one, not a grey wall.
        #expect(canvas.r > 0.85)
    }

    @Test("the pinyin of the reading column is muted")
    func theReadingPinyinIsMuted() {
        let (r, g, b, a) = rgba(WorksheetTheme.readingPinyin())

        #expect(r < 0.05 && g < 0.05 && b < 0.05)
        #expect(abs(a - 0.55) < 0.02)
    }

    // MARK: - The row

    @Test("the pinyin is written below the character")
    func pinyinIsBelowTheCharacter() throws {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let row = WorksheetRow(id: 0, cells: [cell])
        let width = Double(WorksheetLayout.standard.cellWidth)
        let bitmap = render(WorksheetRowView(row: row, layout: WorksheetLayout.standard).frame(
            width: width,
            height: Double(WorksheetLayout.standard.cellHeight + WorksheetLayout.standard.pinyinHeight + WorksheetLayout.standard.rowSpacing),
            alignment: .top
        ))

        let edges = bitmap.borderEdges()
        let cellTop = try #require(edges.first)
        let cellBottom = try #require(edges.last)
        let height = Double(bitmap.height) / Double(bitmap.scale)

        // Nothing is written above the cell: the pinyin is not there.
        #expect(!bitmap.hasInk(in: Rect(x: 0, y: 0, width: width, height: cellTop)))

        // The pinyin is written under the cell.
        #expect(bitmap.hasInk(in: Rect(x: 0, y: cellBottom, width: width, height: height - cellBottom)))
    }

    // MARK: - The group

    @Test("the worksheet leaves no label in the margin")
    func noLabelInTheMargin() {
        let sheet = WorksheetBuilder().build(from: "天下坐全")
        let bitmap = render(WorksheetGroupView(group: sheet.groups[1]))
        let width = Double(bitmap.width) / Double(bitmap.scale)
        let height = Double(bitmap.height) / Double(bitmap.scale)

        // The grid starts at the left of the group: there is no margin.
        #expect(bitmap.hasGreen(in: Rect(x: 0, y: 0, width: 3, height: 3)))

        // And no label is written anywhere.
        #expect(!bitmap.hasRed(in: Rect(x: 0, y: 0, width: width, height: height)))
    }

    @Test("the pinyin of one row is written in the space between two rows")
    func pinyinHasRoomBetweenTwoRows() throws {
        let first = WorksheetRow(id: 0, cells: [WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")])
        let second = WorksheetRow(id: 1, cells: [WorksheetCell(id: 1, character: "下", pinyin: "xià", syllable: nil, isPolyphonic: false, context: "")])
        let group = WorksheetGroup(id: 0, group: .i, rows: [first, second])
        let bitmap = render(WorksheetGroupView(group: group))
        let edges = bitmap.borderEdges()
        let cellTop = try #require(edges.first)
        let firstBottom = try #require(edges.dropFirst().first)
        let secondTop = try #require(edges.dropFirst(2).first)
        let width = Double(bitmap.width) / Double(bitmap.scale)

        // The character is written first: the pinyin follows its own row.
        let firstInk = try #require(bitmap.inkBands().first)
        #expect(firstInk.top >= cellTop)

        // There is room for the pinyin between the two rows of cells.
        #expect(secondTop - firstBottom >= Double(WorksheetLayout.standard.pinyinHeight))

        // And the pinyin is written in that room.
        #expect(bitmap.hasInk(in: Rect(x: 0, y: firstBottom, width: width, height: secondTop - firstBottom)))
    }

    // MARK: - The canvas with nothing on it

    @Test("an empty field says there is no text yet")
    func anEmptyFieldSaysThereIsNoTextYet() {
        let state = WorksheetEmptyState(text: "")

        #expect(state.title == "No text yet")
        #expect(state.message.contains("Type or paste"))
    }

    @Test("text with no Chinese in it says so on the canvas")
    func textWithNoChineseSaysSoOnTheCanvas() {
        let state = WorksheetEmptyState(text: "Hello, world! 🙂 。，！")

        #expect(state.title == "No Chinese characters")
        #expect(state.message.contains("Type or paste"))
    }

    @Test("Chinese that Hanzi has no reading for says so on the canvas")
    func chineseWithNoReadingSaysSoOnTheCanvas() {
        // 𠀀 is in the CJK Extension B block: a Chinese character that the
        // pinyin table has no reading for. The two checks say what the test
        // is about, so that it cannot pass by testing the wrong thing.
        let rare = "\u{20000}"
        #expect(rare.first?.isChinese == true)
        #expect(PinyinResolver().annotate(rare).first?.syllable == nil)

        let state = WorksheetEmptyState(text: rare)

        #expect(state.title == "Nothing to write out")
        #expect(state.message.contains("no reading"))
        // A reader who is told that is told what to do next, in the words of
        // the controls that are on the screen.
        #expect(state.message.contains("Texts"))
        #expect(state.message.contains("field at the top"))

        let phone = WorksheetEmptyState(text: rare, platform: .ios)
        #expect(phone.message.contains("Texts"))
        #expect(phone.message.contains("field at the bottom"))
    }

    // MARK: - A page that is bigger than the room

    @Test("a page bigger than the room has to be panned")
    func aPageBiggerThanTheRoomIsPanned() {
        let room = CGSize(width: 300, height: 500)

        #expect(WorksheetPanning.isNeeded(sheet: CGSize(width: 301, height: 400), in: room))
        #expect(WorksheetPanning.isNeeded(sheet: CGSize(width: 200, height: 501), in: room))
        #expect(WorksheetPanning.isNeeded(sheet: CGSize(width: 600, height: 900), in: room))
    }

    @Test("a page that fits in the room is not panned")
    func aPageThatFitsIsNotPanned() {
        let room = CGSize(width: 300, height: 500)

        #expect(!WorksheetPanning.isNeeded(sheet: CGSize(width: 300, height: 500), in: room))
        #expect(!WorksheetPanning.isNeeded(sheet: CGSize(width: 200, height: 400), in: room))
    }

    @Test("the sheet of a page turned to is the whole paper as it is drawn")
    func theSheetOfATurnedPageIsTheWholePaperAsDrawn() {
        let onPaper = WorksheetLayout(paperSize: .a4, scale: 1)
        let half = onPaper.drawn(at: 0.5)

        #expect(WorksheetPanning.sheet(of: onPaper) == CGSize(width: PaperSize.a4.width, height: PaperSize.a4.height))
        // A sheet drawn smaller is a smaller sheet: the size of the room a
        // page is panned in is the size it is drawn at.
        #expect(WorksheetPanning.sheet(of: half) == CGSize(width: PaperSize.a4.width / 2, height: PaperSize.a4.height / 2))

        // A page turned to is fitted whole, so it is not panned.
        let room = CGSize(width: 400, height: 600)
        let fitted = onPaper.scaled(toFit: room)
        #expect(!WorksheetPanning.isNeeded(sheet: WorksheetPanning.sheet(of: fitted), in: room))
    }

    // MARK: - The colours of the tones

    @Test("every tone colour can be read on the paper")
    func everyToneColourCanBeReadOnThePaper() {
        let paper = components(WorksheetTheme.paper)

        for tone in 1...4 {
            let colour = components(WorksheetTheme.tone(tone, otherwise: .black))
            let ratio = contrast(colour, on: paper)
            #expect(ratio >= 4.5, "the \(WorksheetAccessibility.toneName(tone)) colour is \(ratio):1 on the paper")
        }
    }

    @Test("the four tones are four colours that stay apart")
    func theFourTonesStayApart() {
        let colours = (1...4).map { components(WorksheetTheme.tone($0, otherwise: .black)) }

        for (index, colour) in colours.enumerated() {
            for other in colours[(index + 1)...] {
                let apart = abs(colour.r - other.r) + abs(colour.g - other.g) + abs(colour.b - other.b)
                #expect(apart > 0.3)
            }
        }
    }

    @Test("the quiet pinyin of the reading column can be read on the paper")
    func theQuietPinyinCanBeRead() {
        let paper = components(WorksheetTheme.paper)
        // The pinyin is black at 55%: what is seen is that black laid over
        // the paper, not the black on its own.
        #expect(contrast(seen(WorksheetTheme.readingPinyin(), on: paper), on: paper) >= 4.5)
    }

    @Test("more contrast steps the quiet colours of the sheet forward")
    func moreContrastStepsTheQuietColoursForward() {
        let paper = components(WorksheetTheme.paper)

        // The pinyin of the reading column is the smallest text on the
        // sheet: with more contrast it is black at 78%.
        let quiet = seen(WorksheetTheme.readingPinyin(), on: paper)
        let strong = seen(WorksheetTheme.readingPinyin(highContrast: true), on: paper)
        #expect(contrast(strong, on: paper) > contrast(quiet, on: paper))
        #expect(contrast(strong, on: paper) >= 7)

        // The lines of the grid are not text: what they need is to be seen
        // at all, which is three to one.
        let grid = components(WorksheetTheme.grid())
        let deep = components(WorksheetTheme.grid(highContrast: true))
        #expect(contrast(deep, on: paper) > contrast(grid, on: paper))
        #expect(contrast(deep, on: paper) >= 3)

        // And the quiet colours are still the ones a sheet is drawn in.
        #expect(contrast(grid, on: paper) < 2)
    }

    // MARK: - A page that follows the text size of the reader

    @Test("a page is drawn larger for a reader who has chosen a larger text size")
    func aPageFollowsTheTextSize() {
        #expect(WorksheetTypeScale.multiplier(for: .xSmall) == 1)
        #expect(WorksheetTypeScale.multiplier(for: .large) == 1)
        // The sizes between large and the accessibility sizes are a little
        // larger, not a lot.
        #expect(WorksheetTypeScale.multiplier(for: .xLarge) == 1.1)
        #expect(WorksheetTypeScale.multiplier(for: .xxLarge) == 1.1)
        #expect(WorksheetTypeScale.multiplier(for: .xxxLarge) == 1.1)
        #expect(WorksheetTypeScale.multiplier(for: .accessibility1) == 1.25)
        #expect(WorksheetTypeScale.multiplier(for: .accessibility2) == 1.4)
        #expect(WorksheetTypeScale.multiplier(for: .accessibility3) == 1.6)
        #expect(WorksheetTypeScale.multiplier(for: .accessibility4) == 1.8)
        #expect(WorksheetTypeScale.multiplier(for: .accessibility5) == 2)
    }

    @Test("a larger text size never makes the page smaller")
    func aLargerTextSizeNeverShrinksThePage() {
        let sizes: [DynamicTypeSize] = [
            .xSmall, .small, .medium, .large,
            .xLarge, .xxLarge, .xxxLarge,
            .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5,
        ]

        for (smaller, larger) in zip(sizes, sizes.dropFirst()) {
            #expect(WorksheetTypeScale.multiplier(for: larger) >= WorksheetTypeScale.multiplier(for: smaller))
        }
    }

    @Test("the bar that turns the pages is tall enough to hit, and grows with the text size")
    func thePageBarIsTallEnoughToHit() {
        #expect(WorksheetCanvas.pageBarHeight >= 44)

        let sizes: [DynamicTypeSize] = [
            .xSmall, .small, .medium, .large,
            .xLarge, .xxLarge, .xxxLarge,
            .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5,
        ]
        for size in sizes {
            #expect(WorksheetTypeScale.barHeight(for: size) >= 44)
        }
        for (smaller, larger) in zip(sizes, sizes.dropFirst()) {
            #expect(WorksheetTypeScale.barHeight(for: larger) >= WorksheetTypeScale.barHeight(for: smaller))
        }

        #expect(WorksheetTypeScale.barHeight(for: .large) == 44)
        #expect(WorksheetTypeScale.barHeight(for: .accessibility1) > 44)
        #expect(WorksheetTypeScale.barHeight(for: .accessibility5) >= 80)
    }

    @Test("a page drawn larger on the screen is the same page on the paper")
    func aLargerPageIsTheSameOnPaper() {
        let layout = WorksheetLayout.standard
        let drawn = layout.drawn(at: 1.5)

        #expect(drawn.cellWidth == layout.cellWidth * 1.5)
        #expect(drawn.readingPinyinFontSize == layout.readingPinyinFontSize * 1.5)
        #expect(drawn.onPaper == layout.onPaper)
    }

    // MARK: - A page that would be too small to read

    @Test("a reading page on a narrow screen is drawn larger than the page fits")
    func aReadingPageOnANarrowScreenIsDrawnLarger() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 440, height: 800)
        let room = CGSize(width: 408, height: 768)
        let whole = layout.scaled(toFit: room.width).scale

        let drawn = WorksheetFitting.scale(
            layout: layout,
            room: room,
            canvas: canvas,
            showsGrid: false,
            fitsHeight: false,
            typeScale: 1
        )

        #expect(drawn > whole)
        // The pinyin is as large as the canvas allows: the sheet may reach
        // the edges of the canvas, and no further.
        #expect(layout.drawn(at: drawn).readingPinyinFontSize > layout.drawn(at: whole).readingPinyinFontSize)
        #expect(layout.drawn(at: drawn).readingPinyinFontSize >= 10.5)
        #expect(layout.paperSize.width * drawn <= canvas.width)
    }

    @Test("a worksheet on a narrow screen is drawn larger than the page fits")
    func aWorksheetOnANarrowScreenIsDrawnLarger() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 360, height: 800)
        let room = CGSize(width: 328, height: 768)
        let whole = layout.scaled(toFit: room.width).scale

        let drawn = WorksheetFitting.scale(
            layout: layout,
            room: room,
            canvas: canvas,
            showsGrid: true,
            fitsHeight: false,
            typeScale: 1
        )

        // The pinyin under a square is written at 11 pt, as far as the edges
        // of the canvas allow.
        #expect(drawn > whole)
        #expect(layout.drawn(at: drawn).pinyinFontSize >= 10)
        #expect(layout.paperSize.width * drawn <= canvas.width)
    }

    @Test("a worksheet in a wide window is left as the page fits")
    func aWorksheetInAWideWindowIsLeftAsThePageFits() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 1032, height: 1300)
        let room = CGSize(width: 1000, height: 1268)
        let whole = layout.scaled(toFit: room.width).scale

        let drawn = WorksheetFitting.scale(
            layout: layout,
            room: room,
            canvas: canvas,
            showsGrid: true,
            fitsHeight: false,
            typeScale: 1
        )

        #expect(drawn == whole)
    }

    @Test("a worksheet is raised only as far as its own pinyin needs")
    func aWorksheetIsRaisedOnlyAsFarAsItsOwnPinyinNeeds() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 460, height: 800)
        let room = CGSize(width: 428, height: 768)
        let whole = layout.scaled(toFit: room.width).scale

        let worksheet = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: true, fitsHeight: false, typeScale: 1
        )
        let reading = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: false, fitsHeight: false, typeScale: 1
        )

        // The pinyin under a square is larger than the pinyin of the reading
        // column, so a worksheet that fits with pinyin of 11 pt or more is
        // left where it is, while the page to read is raised until its
        // pinyin is 11 pt.
        #expect(layout.drawn(at: whole).pinyinFontSize >= 11)
        #expect(worksheet == whole)
        #expect(reading > whole)
        #expect(abs(layout.drawn(at: reading).readingPinyinFontSize - 11) < 0.001)
    }

    @Test("a worksheet is drawn larger for a reader who has chosen a larger text size")
    func aWorksheetFollowsTheTextSize() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 440, height: 800)
        let room = CGSize(width: 408, height: 768)

        let normal = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: true, fitsHeight: false, typeScale: 1
        )
        let large = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: true, fitsHeight: false,
            typeScale: WorksheetTypeScale.multiplier(for: .accessibility5)
        )

        #expect(large > normal)
        #expect(large == normal * 2)
    }

    // MARK: - The page at the top of the canvas

    @Test("the page being read is the one whose sheet the top of the canvas is inside")
    func thePageBeingReadIsTheOneTheTopIsInside() {
        let frames: [Int: CGRect] = [
            3: CGRect(x: 0, y: -900, width: 300, height: 400),
            4: CGRect(x: 0, y: -300, width: 300, height: 400),
            5: CGRect(x: 0, y: 220, width: 300, height: 600),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 5, viewportHeight: 700) == 4)
    }

    @Test("a sheet that starts at the top of the canvas is the page being read")
    func aSheetThatStartsAtTheTopIsThePageBeingRead() {
        // The sheet is the last page, and the text goes on below the canvas.
        let frames = [0: CGRect(x: 0, y: 0, width: 300, height: 900)]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 0, viewportHeight: 700) == 0)
    }

    @Test("when the top of the canvas is in the room between two sheets, the sheet below is the page being read")
    func theRoomBetweenTwoSheets() {
        let frames: [Int: CGRect] = [
            3: CGRect(x: 0, y: -500, width: 300, height: 400),
            4: CGRect(x: 0, y: 60, width: 300, height: 400),
            5: CGRect(x: 0, y: 700, width: 300, height: 400),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 5, viewportHeight: 700) == 4)
    }

    @Test("sheets that have scrolled out of sight are not the page being read")
    func sheetsOutOfSightAreNotThePageBeingRead() {
        let frames: [Int: CGRect] = [
            3: CGRect(x: 0, y: -1200, width: 300, height: 400),
            4: CGRect(x: 0, y: -700, width: 300, height: 400),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 4, viewportHeight: 700) == nil)
    }


    @Test("of two sheets that hold the top of the canvas, the one that passed it last is the page being read")
    func ofTwoSheetsHoldingTheTop() {
        // Sheets do not lie over one another as a rule, and a frame that
        // says they do is a frame taken while they were moving: the sheet
        // whose top is nearest the top of the canvas is the one being read.
        let frames: [Int: CGRect] = [
            4: CGRect(x: 0, y: -600, width: 300, height: 800),
            5: CGRect(x: 0, y: -100, width: 300, height: 900),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 5, viewportHeight: 700) == 5)
    }

    @Test("a canvas with no sheet on it says nothing about the page being read")
    func aCanvasWithNoSheetSaysNothing() {
        #expect(WorksheetPageTops.pageAtTop([:], lastPage: 0, viewportHeight: 700) == nil)
    }

    @Test("at the end of the text the page being read is the last page")
    func atTheEndOfTheTextThePageBeingReadIsTheLastPage() {
        // The canvas has scrolled as far as it can: the last sheet is whole
        // and the room under it is in sight. The sheet above it holds the
        // top of the canvas only because the text ran out, and the reader
        // is at the end of the text, not on the page before the last one.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -500, width: 300, height: 800),
            150: CGRect(x: 0, y: 380, width: 300, height: 280),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 700) == 150)
    }

    @Test("the end of the text is known although the canvas stops short of the room under the last sheet")
    func theEndOfTheTextIsKnownWithoutTheRoomUnderTheLastSheet() {
        // What the tablet showed when the reader turned to the last page of
        // a text of 151 pages: the canvas had scrolled to the last sheet and
        // stopped with a few points of canvas under it, not the room that
        // belongs to it. The text has run out all the same, and the reader
        // is on the last page and not on the one before it.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -611, width: 300, height: 842),
            150: CGRect(x: 0, y: 271, width: 300, height: 841.9),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 1129) == 150)
    }

    @Test("a last sheet whose bottom is at the very edge of the canvas has run out of text")
    func aLastSheetAtTheVeryEdgeOfTheCanvasHasRunOut() {
        // A scroll lands on whole points, and can leave the last sheet with
        // its bottom exactly at the bottom of the canvas.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -611, width: 300, height: 842),
            150: CGRect(x: 0, y: 287, width: 300, height: 842),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 1129) == 150)
    }

    @Test("a sheet that holds the top of the canvas is the page being read while the text goes on below")
    func aSheetThatHoldsTheTopWhileTheTextGoesOn() {
        // The same canvas with more text under the last sheet: it can still
        // be scrolled, and the page at the top is the page being read.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -500, width: 300, height: 800),
            150: CGRect(x: 0, y: 380, width: 300, height: 400),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 700) == 149)
    }

    @Test("a text that fits the canvas keeps its first page")
    func aTextThatFitsTheCanvasKeepsItsFirstPage() {
        // Both sheets are in sight and neither holds the top of the canvas.
        // The text has run out below because it is short, not because the
        // reader has read to its end.
        let frames: [Int: CGRect] = [
            0: CGRect(x: 0, y: 40, width: 300, height: 200),
            1: CGRect(x: 0, y: 320, width: 300, height: 200),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 1, viewportHeight: 700) == 0)
    }

    @Test("the end of the text is not known while the last sheet has not been laid out")
    func theEndOfTheTextIsNotKnownWithoutTheLastSheet() {
        let frames: [Int: CGRect] = [
            148: CGRect(x: 0, y: -500, width: 300, height: 800),
            149: CGRect(x: 0, y: 380, width: 300, height: 200),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 700) == 148)
    }

    @Test("a canvas that has scrolled past the last sheet does not say the text has run out")
    func aCanvasPastTheLastSheetDoesNotSayTheTextHasRunOut() {
        // The last sheet is out of sight above the canvas: nothing says that
        // the canvas is at the end of the text, and the sheet that holds the
        // top edge is the page being read.
        let frames: [Int: CGRect] = [
            148: CGRect(x: 0, y: -500, width: 300, height: 800),
            150: CGRect(x: 0, y: -900, width: 300, height: 800),
        ]

        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: 150, viewportHeight: 700) == 148)
    }

    // MARK: - The page the canvas was asked to show

    @Test("a page whose sheet is at the top of the canvas is shown")
    func aPageAtTheTopIsShown() {
        let frames = [4: CGRect(x: 0, y: 40, width: 300, height: 800)]

        #expect(WorksheetPageTops.isShown(
            4, in: frames, room: 40, lastPage: 10, viewportHeight: 700
        ))
    }

    @Test("a page whose sheet is a hair from the top of the canvas is shown")
    func aPageAHairFromTheTopIsShown() {
        // A scroll lands on whole points, and a sheet can be laid out a
        // fraction of a point from where it was asked for.
        let frames = [4: CGRect(x: 0, y: 40.5, width: 300, height: 800)]

        #expect(WorksheetPageTops.isShown(
            4, in: frames, room: 40, lastPage: 10, viewportHeight: 700
        ))
    }

    @Test("a page whose sheet is far from the top of the canvas is not shown")
    func aPageFarFromTheTopIsNotShown() {
        // The canvas of a text that was just chosen was left 207.5 pt from
        // where it was asked for: the page is at the top of the canvas, and
        // is not shown from its top.
        let frames = [0: CGRect(x: 0, y: -167.5, width: 300, height: 800)]

        #expect(!WorksheetPageTops.isShown(
            0, in: frames, room: 40, lastPage: 150, viewportHeight: 700
        ))
    }

    @Test("a page that has not been laid out is not shown")
    func aPageThatHasNotBeenLaidOutIsNotShown() {
        #expect(!WorksheetPageTops.isShown(
            4, in: [:], room: 40, lastPage: 10, viewportHeight: 700
        ))
    }

    @Test("the last page is shown when the canvas has run out of text below it")
    func theLastPageIsShownAtTheEndOfTheText() {
        // A canvas with no text left under the last sheet cannot put that
        // sheet at its top: it is shown as far as the text goes.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -500, width: 300, height: 800),
            150: CGRect(x: 0, y: 380, width: 300, height: 280),
        ]

        #expect(WorksheetPageTops.isShown(
            150, in: frames, room: 40, lastPage: 150, viewportHeight: 700
        ))
    }

    @Test("the last page is shown although the canvas stops short of the room under it")
    func theLastPageIsShownWithoutTheRoomUnderIt() {
        // The tablet again: the canvas cannot put the last sheet at its top,
        // and it has not scrolled to the very end of the room under it. The
        // page is shown as far as the text goes.
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -611, width: 300, height: 842),
            150: CGRect(x: 0, y: 271, width: 300, height: 841.9),
        ]

        #expect(WorksheetPageTops.isShown(
            150, in: frames, room: 40, lastPage: 150, viewportHeight: 1129
        ))
    }

    @Test("a page that is out of sight is not shown although the canvas has run out of text")
    func aPageOutOfSightIsNotShownAtTheEndOfTheText() {
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -900, width: 300, height: 400),
            150: CGRect(x: 0, y: 380, width: 300, height: 280),
        ]

        #expect(!WorksheetPageTops.isShown(
            149, in: frames, room: 40, lastPage: 150, viewportHeight: 700
        ))
    }

    @Test("a page below the top of the canvas is not shown while the text goes on below")
    func aPageBelowTheTopIsNotShownWhileTheTextGoesOn() {
        let frames: [Int: CGRect] = [
            149: CGRect(x: 0, y: -500, width: 300, height: 800),
            150: CGRect(x: 0, y: 380, width: 300, height: 400),
        ]

        #expect(!WorksheetPageTops.isShown(
            150, in: frames, room: 40, lastPage: 150, viewportHeight: 700
        ))
    }

    @Test("a wide screen is left as the page fits")
    func aWideScreenIsLeftAsThePageFits() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 1032, height: 1300)
        let room = CGSize(width: 1000, height: 1268)
        let whole = layout.scaled(toFit: room.width).scale

        let drawn = WorksheetFitting.scale(
            layout: layout,
            room: room,
            canvas: canvas,
            showsGrid: false,
            fitsHeight: false,
            typeScale: 1
        )

        #expect(drawn == whole)
    }

    @Test("a larger text size draws the page larger still")
    func aLargerTextSizeDrawsThePageLargerStill() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 440, height: 800)
        let room = CGSize(width: 408, height: 768)

        let normal = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: false, fitsHeight: false, typeScale: 1
        )
        let large = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: false, fitsHeight: false, typeScale: 2
        )

        #expect(large == normal * 2)
    }

    @Test("a page turned to in paged mode is fitted to the height of the window as well")
    func aPagedPageIsFittedToTheWindow() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 800, height: 500)
        let room = CGSize(width: 768, height: 468)

        let drawn = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: true, fitsHeight: true, typeScale: 1
        )

        #expect(drawn == layout.scaled(toFit: room).scale)
    }

    @Test("a page turned to in paged mode is the whole sheet, read or written")
    func aPagedReadingPageIsFittedWhole() {
        let layout = WorksheetLayout.standard
        let canvas = CGSize(width: 440, height: 800)
        let room = CGSize(width: 408, height: 614)

        let drawn = WorksheetFitting.scale(
            layout: layout, room: room, canvas: canvas,
            showsGrid: false, fitsHeight: true, typeScale: 1
        )

        // One page at a time is seen whole: the sheet is not drawn larger
        // than the room to make the pinyin bigger.
        #expect(drawn == layout.scaled(toFit: room).scale)
        #expect(layout.paperSize.height * drawn <= room.height)
    }


    // MARK: - The canvas with nothing on it

    @Test("the empty canvas names the controls that are on the screen")
    func theEmptyCanvasNamesTheControls() {
        let mac = WorksheetEmptyState(text: "", platform: .mac)
        #expect(mac.title == "No text yet")
        #expect(mac.message.contains("field at the top"))
        #expect(mac.message.contains("Texts"))
        #expect(mac.message.contains("Open a File…"))
        #expect(mac.message.contains("pinyin"))

        let phone = WorksheetEmptyState(text: "", platform: .ios)
        #expect(phone.message.contains("field at the bottom"))
        #expect(phone.message.contains("Texts"))
        #expect(phone.message.contains("photo"))
        #expect(phone.message.contains("pinyin"))
        #expect(!phone.message.contains("Open a File…"))
        #expect(mac.message != phone.message)
    }

    @Test("text with no Chinese in it is told what to do, on every platform")
    func textWithNoChineseIsToldWhatToDo() {
        for platform in [WorksheetPlatform.mac, .ios] {
            let state = WorksheetEmptyState(text: "Hello", platform: platform)

            #expect(state.title == "No Chinese characters")
            #expect(state.message.contains("Type or paste"))
        }
    }

    #if canImport(UIKit)
    @Test("the canvas of the light appearance is the warm grey of the desk")
    func theLightCanvasIsTheDesk() {
        let light = UIColor(WorksheetTheme.canvas)
            .resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        light.getRed(&r, green: &g, blue: &b, alpha: &a)

        #expect(abs(r - 0.914) < 0.01)
        #expect(abs(g - 0.910) < 0.01)
        #expect(abs(b - 0.898) < 0.01)
    }
    #endif

    #if canImport(UIKit)
    // A test bundle with no application of its own has no scene to make a
    // window with, so the window is made by its frame. The initializer that
    // takes a frame is the one the system no longer recommends, and it is
    // said so here rather than left as a warning in the build.
    @available(iOS, deprecated: 26.0)
    @Test("the buttons that turn the pages can be hit in a square of 44 pt")
    func theButtonsThatTurnThePagesCanBeHit() async throws {
        let defaults = UserDefaults(suiteName: "hanzi.tests." + UUID().uuidString)!
        let session = WorksheetSession(
            text: String(repeating: "天下田鸟家小桥片", count: 40),
            store: SettingsStore(defaults: defaults)
        )
        #expect(session.pages.count > 1)

        let host = UIHostingController(rootView: PageTurnBar(session: session))
        host.view.frame = CGRect(x: 0, y: 0, width: 393, height: 44)
        let window = UIWindow(frame: host.view.frame)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.layoutIfNeeded()
        // What a screen reader is given is made once the view has been laid
        // out, and not while it is being laid out.
        try? await Task.sleep(for: .milliseconds(300))
        host.view.layoutIfNeeded()

        let elements = accessibilityElements(in: host.view)
        let previous = try #require(elements.first { $0.accessibilityLabel == "Previous page" })
        let next = try #require(elements.first { $0.accessibilityLabel == "Next page" })
        for element in [previous, next] {
            #expect(element.accessibilityFrame.width >= 44, "\(element.accessibilityFrame)")
            #expect(element.accessibilityFrame.height >= 44, "\(element.accessibilityFrame)")
        }
    }

    /// Every element a screen reader is given in a view, and in the views
    /// inside it.
    private func accessibilityElements(in view: UIView) -> [NSObject] {
        var found: [NSObject] = []
        if let elements = view.accessibilityElements {
            found += elements.compactMap { $0 as? NSObject }
        } else {
            var index = 0
            while let element = view.accessibilityElement(at: index) as? NSObject {
                found.append(element)
                index += 1
            }
        }
        for subview in view.subviews {
            found += accessibilityElements(in: subview)
        }
        return found
    }
    #endif

    // MARK: - The page the canvas is asked to show

    @Test("a page wider than the canvas is shown from its leading edge")
    func aWidePageStartsAtItsLeadingEdge() {
        let anchor = WorksheetScrollAnchor.anchor(sheetWidth: 704, canvasWidth: 440)

        // A page centred in a canvas too narrow for it is cut off at both
        // edges, and the first character of every line is out of sight.
        #expect(anchor.x == 0)
        #expect(anchor.y == 0)
    }

    @Test("a page that fits the canvas is centred")
    func aPageThatFitsIsCentred() {
        let anchor = WorksheetScrollAnchor.anchor(sheetWidth: 595, canvasWidth: 1024)

        #expect(anchor.x == 0.5)
        #expect(anchor.y == 0)
    }

    @Test("a page exactly as wide as the canvas is centred")
    func aPageAsWideAsTheCanvasIsCentred() {
        let anchor = WorksheetScrollAnchor.anchor(sheetWidth: 440, canvasWidth: 440)

        #expect(anchor.x == 0.5)
        #expect(anchor.y == 0)
    }

    // MARK: - The canvas being asked until it shows the page

    @Test("the canvas is asked again while it does not show the page asked for")
    func askedAgainWhileThePageIsNotShown() {
        var ask = WorksheetScrollAsk(target: 4)

        let again = ask.laidOut(showsThePage: false)
        #expect(again)
        #expect(!ask.isSettled)
    }

    @Test("a canvas that has laid out no sheet is asked again")
    func aCanvasThatHasLaidOutNoSheetIsAskedAgain() {
        var ask = WorksheetScrollAsk(target: 0)

        let again = ask.laidOut(showsThePage: false)
        #expect(again)
        #expect(!ask.isSettled)
    }

    @Test("a canvas that already shows the page is not scrolled")
    func aCanvasThatShowsThePageIsNotScrolled() {
        // A canvas that has just been made starts at the top of the text,
        // which is the page a new text is read from. Scrolling it to a page
        // it already shows moved it seven pages away on the tablet.
        #expect(!WorksheetScrollAsk.shouldScroll(showsThePage: true))
    }

    @Test("a canvas that does not show the page is scrolled")
    func aCanvasThatDoesNotShowThePageIsScrolled() {
        #expect(WorksheetScrollAsk.shouldScroll(showsThePage: false))
    }

    @Test("the canvas is asked once more after it shows the page, and not again when it stays")
    func askedOnceMoreAfterThePageIsShown() {
        var ask = WorksheetScrollAsk(target: 4)

        // Shown once: asked once more, to be sure that it stays.
        let again = ask.laidOut(showsThePage: true)
        #expect(again)
        #expect(!ask.isSettled)
        // Shown twice running: the ask is over.
        let settled = ask.laidOut(showsThePage: true)
        #expect(!settled)
        #expect(ask.isSettled)
    }

    @Test("a page that is shown and then lost is asked for again")
    func aPageShownAndThenLostIsAskedForAgain() {
        var ask = WorksheetScrollAsk(target: 4)

        _ = ask.laidOut(showsThePage: true)
        // The frames of a canvas that is laid out again can say the page is
        // there while it is not: a page shown for a moment and then lost
        // has not been shown.
        let lost = ask.laidOut(showsThePage: false)
        #expect(lost)
        #expect(!ask.isSettled)

        let shownAgain = ask.laidOut(showsThePage: true)
        #expect(shownAgain)
        let settled = ask.laidOut(showsThePage: true)
        #expect(!settled)
        #expect(ask.isSettled)
    }

    // MARK: - What the canvas has laid out

    @Test("a sheet that is laid out is in the frames of the canvas")
    func aSheetThatIsLaidOutIsInTheFrames() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))

        #expect(ledger.frames(of: 1)[3] == CGRect(x: 0, y: 40, width: 595, height: 700))
    }

    @Test("a sheet that is laid out again is where it is now")
    func aSheetLaidOutAgainIsWhereItIsNow() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: -200, width: 595, height: 700))

        #expect(ledger.frames(of: 1)[3]?.minY == -200)
    }

    @Test("a sheet that is laid out again keeps the frame of the sheet that is drawn now")
    func aSheetLaidOutAgainKeepsTheFrameOfTheSheetDrawnNow() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        // The canvas is laid out again, because a message took room from it
        // or the bar that turns the pages came: the page is still drawn, so
        // a new sheet takes the place of the one before it, and the one
        // before it goes after the new one has been laid out. Its going must
        // not take the frame of the sheet that is drawn now: with no frame
        // for the page it was asked to show, a canvas that had just been
        // made followed the reader to the page after it.
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 120, width: 595, height: 700))
        ledger.gone(3, of: 1, stillDrawn: true)

        #expect(ledger.frames(of: 1)[3]?.minY == 120)
    }

    @Test("a sheet that has gone is not in the frames of the canvas")
    func aSheetThatHasGoneIsNotInTheFrames() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        ledger.gone(3, of: 1, stillDrawn: false)

        #expect(ledger.frames(of: 1)[3] == nil)
    }

    @Test("a sheet that has gone is not the page at the top of the canvas")
    func aSheetThatHasGoneIsNotThePageAtTheTop() {
        let ledger = WorksheetCanvasLedger()
        // A sheet that was laid out for a moment, at the top of the canvas,
        // and has gone: the canvas shows the first page. A canvas that was
        // told of a text that had just been chosen reported page 8 of 151
        // for this reason.
        ledger.laidOut(7, on: 1, frame: CGRect(x: 0, y: -100, width: 595, height: 700))
        ledger.gone(7, of: 1, stillDrawn: false)
        ledger.laidOut(0, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))

        #expect(WorksheetPageTops.pageAtTop(ledger.frames(of: 1), lastPage: 150, viewportHeight: 1129) == 0)
    }

    @Test("a canvas that is made again does not keep the frames of the canvas before it")
    func aCanvasMadeAgainDoesNotKeepTheFramesBeforeIt() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        ledger.laidOut(0, on: 2, frame: CGRect(x: 0, y: 40, width: 595, height: 700))

        #expect(ledger.frames(of: 1).isEmpty)
        #expect(ledger.frames(of: 2)[0] != nil)
    }

    @Test("a sheet of a canvas that has gone does not take the sheet of the canvas that replaced it")
    func aSheetOfACanvasThatHasGoneDoesNotTakeTheNewSheet() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        // The canvas is made again: the sheet of the canvas before it goes
        // after the sheet of the new canvas has been laid out.
        ledger.laidOut(3, on: 2, frame: CGRect(x: 0, y: 120, width: 595, height: 700))
        ledger.gone(3, of: 1, stillDrawn: false)

        #expect(ledger.frames(of: 2)[3]?.minY == 120)
    }

    @Test("a sheet that is laid out does not take the frames of the other sheets of its canvas")
    func aSheetLaidOutDoesNotTakeTheOtherSheets() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(0, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        ledger.laidOut(1, on: 1, frame: CGRect(x: 0, y: 800, width: 595, height: 700))

        #expect(ledger.frames(of: 1).count == 2)
    }

    @Test("the frames of a canvas are not the frames of another canvas")
    func theFramesOfACanvasAreNotThoseOfAnother() {
        let ledger = WorksheetCanvasLedger()
        ledger.laidOut(3, on: 1, frame: CGRect(x: 0, y: 40, width: 595, height: 700))
        ledger.laidOut(3, on: 2, frame: CGRect(x: 0, y: -300, width: 595, height: 700))

        #expect(ledger.frames(of: 1).isEmpty)
        #expect(ledger.frames(of: 2)[3]?.minY == -300)
    }

    // MARK: - Where the sheets of the canvas are

    @Test("the canvas is told how tall a sheet is, and the sheet is drawn exactly that tall")
    func theSheetIsDrawnAsTallAsTheCanvasIsTold() throws {
        // The canvas of a text to read is laid out from the heights of its
        // sheets. A sheet whose height is measured can be measured one way
        // while the canvas is estimating and another way when it is drawn:
        // on the tablet the sheets of a text that had just been chosen were
        // laid out over one another, and a text of 151 pages was shown from
        // page 8.
        for scale in [CGFloat(1), 0.62] {
            for title in ["", "第1章"] {
                for text in ["天下田鸟家小桥片", "天下田鸟家小桥片天下田鸟家小桥片天下田鸟家小桥片天下田鸟家小桥片"] {
                let page = WorksheetPage(
                    id: 0,
                    title: title,
                    worksheet: WorksheetBuilder().buildUngrouped(from: text)
                )
                let layout = WorksheetLayout.standard.drawn(at: scale)
                let stack = WorksheetSheetStack(
                    pages: [page],
                    layout: layout,
                    padding: 40
                )
                let height = stack.sheetHeight(of: page)

                // The sheet draws itself as tall as the canvas was told it
                // is: a sheet told a height it does not have is a sheet that
                // runs over the rule under it, or a sheet with a hole of
                // canvas under it.
                let drawn = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay()))
                #expect(abs(Double(drawn.height) / Double(drawn.scale) - height) <= 2)

                // And the sheet that is given that height is not cut off.
                let framed = render(
                    WorksheetPageView(page: page, layout: layout, display: PageDisplay())
                        .frame(height: height, alignment: .top)
                )
                let sheet = try #require(framed.paperBounds())
                #expect(abs(sheet.height - height) <= 2)
                }
            }
        }
    }

    @Test("the text of a page to read stays inside the paper")
    func theTextOfAReadingPageStaysInsideThePaper() throws {
        // A page of the app is cut to fit the paper before it is drawn, and
        // the sheet that is drawn is the whole sheet of paper.
        let layout = WorksheetLayout.standard
        let cells = WorksheetBuilder().buildUngrouped(from: "天下田鸟家小桥片天下田鸟家小桥片天下田鸟家小桥片").lines[0].cells
        let rows = layout.readingRows(of: cells)
        let worksheet = Worksheet(
            groups: [],
            lines: rows.enumerated().map { WorksheetLine(id: $0.offset, cells: $0.element) },
            characters: [],
            source: ""
        )

        for title in ["", "第1章"] {
            let page = WorksheetPage(id: 0, title: title, worksheet: worksheet)
            let bitmap = render(WorksheetPageView(page: page, layout: layout, display: PageDisplay()))
            let sheet = try #require(bitmap.paperBounds())

            #expect(abs(sheet.height - layout.paperSize.height) <= 2)

            // The text ends above the margin at the foot of the sheet.
            let textBottom = layout.readingSheetRoom(isTitled: !title.isEmpty)
                + layout.readingHeight(of: worksheet)
            #expect(textBottom <= layout.paperSize.height - layout.margin + 1)
        }
    }

    @Test("a worksheet sheet is the whole sheet of paper, at any scale")
    func aWorksheetSheetIsTheWholePaper() {
        let page = WorksheetPage(
            id: 0,
            title: "第1章",
            worksheet: WorksheetBuilder().buildUngrouped(from: "天下")
        )

        for scale in [CGFloat(1), 0.5] {
            let layout = WorksheetLayout.standard.drawn(at: scale)
            let stack = WorksheetSheetStack(
                pages: [page],
                layout: layout,
                padding: 40
            )

            #expect(stack.sheetHeight(of: page) == layout.paperSize.height * scale)
        }
    }

    @Test("every sheet of the canvas is a whole sheet of paper")
    func everySheetOfTheCanvasIsAWholeSheetOfPaper() {
        let pages = readingPages
        for scale in [CGFloat(1), 0.62] {
            let layout = WorksheetLayout.standard.drawn(at: scale)
            let stack = WorksheetSheetStack(pages: pages, layout: layout, padding: 40)

            for page in pages {
                #expect(stack.sheetHeight(of: page) == layout.paperSize.height * scale)
            }
        }
    }

    @Test("every sheet of the canvas is below the one before it, with the rule between them")
    func everySheetIsBelowTheOneBeforeIt() {
        let pages = [
            WorksheetPage(id: 0, title: "第1章", worksheet: WorksheetBuilder().buildUngrouped(from: "天下田鸟")),
            WorksheetPage(id: 1, title: "", worksheet: WorksheetBuilder().buildUngrouped(from: "家小桥片")),
            WorksheetPage(id: 2, title: "", worksheet: WorksheetBuilder().buildUngrouped(from: "天"))
        ]
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard.drawn(at: 0.7),
            padding: 40
        )

        #expect(stack.top(of: pages[0]) == 40)
        for index in 1..<pages.count {
            let before = pages[index - 1]
            let underTheSheetBefore = stack.top(of: before) + stack.sheetHeight(of: before)
            let underTheRule = underTheSheetBefore + WorksheetSheetStack.ruleHeight
            // The sheet of the next page starts after the rule and the room
            // above its own sheet.
            #expect(stack.top(of: pages[index]) == underTheRule + stack.padding)
        }
        // The last sheet has the room of the canvas under it, and the canvas
        // ends there.
        #expect(stack.height == stack.top(of: pages[2]) + stack.sheetHeight(of: pages[2]) + 40)
    }

    @Test("a canvas scrolled to a page shows that page from its top")
    func aCanvasScrolledToAPageShowsThatPage() {
        let pages = readingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard.drawn(at: 0.7),
            padding: 40
        )

        let frames = stack.frames(scrolledTo: 1, viewportHeight: 300)

        // The sheet of the page is at the top of the canvas, with the room
        // that belongs to it above it.
        #expect(frames[1]?.minY == stack.padding)
        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: pages.count - 1, viewportHeight: 300) == 1)
        #expect(WorksheetPageTops.isShown(1, in: frames, room: 40, lastPage: pages.count - 1, viewportHeight: 300))
    }

    @Test("a canvas shorter than a sheet shows the last page from its top")
    func aShortCanvasShowsTheLastPageFromItsTop() throws {
        let pages = readingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard.drawn(at: 0.7),
            padding: 40
        )

        let frames = stack.frames(scrolledTo: pages.count - 1, viewportHeight: 300)

        // A sheet is taller than this canvas, so the canvas can put the last
        // sheet at its top: the reader is shown the top of the last page.
        let last = try #require(frames[pages.count - 1])
        #expect(last.minY == stack.padding)
        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: pages.count - 1, viewportHeight: 300) == pages.count - 1)
        #expect(
            WorksheetPageTops.isShown(
                pages.count - 1,
                in: frames,
                room: 40,
                lastPage: pages.count - 1,
                viewportHeight: 300
            )
        )
    }

    @Test("a canvas taller than a sheet has run out of text at the last page")
    func aTallCanvasHasRunOutAtTheLastPage() throws {
        let pages = readingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard.drawn(at: 0.7),
            padding: 40
        )

        let frames = stack.frames(scrolledTo: pages.count - 1, viewportHeight: 1200)

        // The canvas has scrolled as far as it can: the last sheet cannot be
        // put at its top, and the page being read is the last page.
        let last = try #require(frames[pages.count - 1])
        #expect(last.minY > stack.padding)
        #expect(last.maxY <= 1200)
        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: pages.count - 1, viewportHeight: 1200) == pages.count - 1)
        #expect(
            WorksheetPageTops.isShown(
                pages.count - 1,
                in: frames,
                room: 40,
                lastPage: pages.count - 1,
                viewportHeight: 1200
            )
        )
    }

    @Test("a canvas scrolled to the first page of the text is at the top of the text")
    func aCanvasScrolledToTheFirstPageIsAtTheTop() {
        let pages = readingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard.drawn(at: 0.7),
            padding: 40
        )

        let frames = stack.frames(scrolledTo: 0, viewportHeight: 300)

        #expect(frames[0]?.minY == 40)
        #expect(WorksheetPageTops.pageAtTop(frames, lastPage: pages.count - 1, viewportHeight: 300) == 0)
    }

    /// Three pages to read: one with a heading, one without, and a last page
    /// with a single character on it.
    private var readingPages: [WorksheetPage] {
        [
            WorksheetPage(id: 0, title: "第1章", worksheet: WorksheetBuilder().buildUngrouped(from: "天下田鸟")),
            WorksheetPage(id: 1, title: "", worksheet: WorksheetBuilder().buildUngrouped(from: "家小桥片")),
            WorksheetPage(id: 2, title: "", worksheet: WorksheetBuilder().buildUngrouped(from: "天"))
        ]
    }

    @Test("the sheets that are drawn are the sheets around the place the canvas is at")
    func theSheetsDrawnAreThoseAroundThePlace() {
        let pages = manyReadingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard,
            padding: 40
        )
        let room = CGSize(width: 900, height: 1000)

        // A canvas at the top of the text draws the first sheets, and not
        // the last one.
        let atTheTop = stack.drawnPages(at: 0, room: room)
        #expect(atTheTop.contains(0))
        #expect(!atTheTop.contains(pages.count - 1))

        // A canvas at the end of the text draws the last sheets, and not the
        // first one.
        let atTheEnd = stack.drawnPages(at: stack.height - room.height, room: room)
        #expect(atTheEnd.contains(pages.count - 1))
        #expect(!atTheEnd.contains(0))
    }

    @Test("a sheet is drawn from a room above the canvas to two rooms below it")
    func aSheetIsDrawnFromOneRoomAboveToTwoRoomsBelow() throws {
        let pages = manyReadingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard,
            padding: 40
        )
        let room = CGSize(width: 900, height: 1000)
        // A hundred points into the place of page 20.
        let place: CGFloat = stack.top(of: pages[20]) - 40 + 100

        // The sheet the canvas is at is drawn, and so are the sheets just
        // above it and just below it.
        #expect(stack.drawnPages(at: place, room: room).contains(19))
        #expect(stack.drawnPages(at: place, room: room).contains(20))
        #expect(stack.drawnPages(at: place, room: room).contains(21))

        // A sheet that is more than a room below the canvas and less than two
        // is drawn: it is the sheet the reader is about to see.
        let below = try #require(pages.first { stack.top(of: $0) > place + room.height * 1.2 })
        #expect(stack.top(of: below) < place + room.height * 2)
        #expect(stack.drawnPages(at: place, room: room).contains(below.id))

        // A sheet that is more than two rooms below the canvas is not drawn
        // yet, and neither is a sheet that is more than a room above it.
        #expect(!stack.drawnPages(at: place, room: room).contains(30))
        #expect(!stack.drawnPages(at: place, room: room).contains(2))
    }

    @Test("the sheets that are drawn are a run of pages")
    func theSheetsDrawnAreARunOfPages() {
        let pages = manyReadingPages
        let stack = WorksheetSheetStack(
            pages: pages,
            layout: WorksheetLayout.standard,
            padding: 40
        )

        let drawn = stack.drawnPages(at: stack.top(of: pages[10]), room: CGSize(width: 900, height: 1000))

        #expect(drawn.lowerBound <= 10)
        #expect(drawn.upperBound >= 10)
        #expect(drawn.count >= 2)
        #expect(drawn.count < pages.count)
    }

    /// Forty pages to read, all of them full of text.
    private var manyReadingPages: [WorksheetPage] {
        (0..<40).map { index in
            WorksheetPage(
                id: index,
                title: index % 5 == 0 ? "第\(index / 5 + 1)章" : "",
                worksheet: WorksheetBuilder().buildUngrouped(from: "天下田鸟家小桥片天下田鸟家小桥片天下田鸟家小桥片")
            )
        }
    }

    // MARK: - Helpers

    /// The contrast of one colour against another, as WCAG counts it.
    private func contrast(
        _ colour: (r: Double, g: Double, b: Double),
        on other: (r: Double, g: Double, b: Double)
    ) -> Double {
        let first = luminance(colour)
        let second = luminance(other)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    /// The relative luminance of a colour, as WCAG counts it.
    private func luminance(_ colour: (r: Double, g: Double, b: Double)) -> Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(colour.r) + 0.7152 * channel(colour.g) + 0.0722 * channel(colour.b)
    }

    /// A cell whose pinyin carries the first tone, which is drawn red.
    private var toneCell: WorksheetCell {
        WorksheetCell(
            id: 0,
            character: "天",
            pinyin: "tiān",
            syllable: SyllableDecomposer.syllable(from: "tiān"),
            isPolyphonic: false,
            context: ""
        )
    }

    /// The red, green, and blue of a colour, in the sRGB space.
    private func components(_ color: Color) -> (r: Double, g: Double, b: Double) {
        let (r, g, b, _) = rgba(color)
        return (r, g, b)
    }

    /// What a colour that lies over the paper looks like: the colour it is
    /// drawn in, laid over the colour of the paper.
    private func seen(
        _ color: Color,
        on paper: (r: Double, g: Double, b: Double)
    ) -> (r: Double, g: Double, b: Double) {
        let (r, g, b, a) = rgba(color)
        return (
            r: paper.r * (1 - a) + r * a,
            g: paper.g * (1 - a) + g * a,
            b: paper.b * (1 - a) + b * a
        )
    }

    /// The red, green, blue, and alpha of a colour, in the sRGB space.
    private func rgba(_ color: Color) -> (r: Double, g: Double, b: Double, a: Double) {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b), Double(a))
        #elseif canImport(AppKit)
        let converted = NSColor(color).usingColorSpace(.sRGB) ?? .white
        return (
            Double(converted.redComponent),
            Double(converted.greenComponent),
            Double(converted.blueComponent),
            Double(converted.alphaComponent)
        )
        #else
        return (0, 0, 0, 1)
        #endif
    }

    /// Draws a view off screen and returns the pixels.
    private func render(_ view: some View) -> Bitmap {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage else {
            Issue.record("the view did not render")
            return Bitmap(width: 0, height: 0, pixels: [], scale: 1)
        }
        return Bitmap(image, scale: Double(renderer.scale))
    }
}

/// A rectangle in the points of a view.
private struct Rect {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

/// The pixels of a rendered view.
private struct Bitmap {
    let width: Int
    let height: Int
    /// Red, green, blue, alpha bytes, top row first.
    let pixels: [UInt8]
    /// How many device pixels there are to a point.
    let scale: Double

    init(width: Int, height: Int, pixels: [UInt8], scale: Double) {
        self.width = width
        self.height = height
        self.pixels = pixels
        self.scale = scale
    }

    init(_ image: CGImage, scale: Double) {
        let width = image.width
        let height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        bytes.withUnsafeMutableBytes { raw in
            guard let context = CGContext(
                data: raw.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        self.init(width: width, height: height, pixels: bytes, scale: scale)
    }

    /// The colour at a point, measured in points from the top left.
    func at(_ x: Double, _ y: Double) -> (r: Int, g: Int, b: Int, a: Int) {
        let px = Int(x * scale)
        let py = Int(y * scale)
        guard px >= 0, px < width, py >= 0, py < height else { return (255, 255, 255, 255) }
        // The bitmap's first row is the top of the image.
        let offset = (py * width + px) * 4
        return (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]), Int(pixels[offset + 3]))
    }

    /// Whether a pixel carries the green tint of the grid.
    func isGreen(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && g > r && g >= b
    }

    /// Whether a pixel carries the red of a label.
    func isRed(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && r > g + 25 && r > b + 15
    }

    /// Whether a pixel carries the warm paper of the sheet.
    func isPaper(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && abs(r - 250) <= 8 && abs(g - 248) <= 8 && abs(b - 245) <= 8
    }

    /// The bounds of the pixels that carry the paper of the sheet.
    func paperBounds() -> Rect? {
        var minX = Double(width), minY = Double(height), maxX = -1.0, maxY = -1.0
        for py in 0..<height {
            for px in 0..<width {
                let offset = (py * width + px) * 4
                let r = Int(pixels[offset]), g = Int(pixels[offset + 1])
                let b = Int(pixels[offset + 2]), a = Int(pixels[offset + 3])
                guard a > 200, abs(r - 250) <= 8, abs(g - 248) <= 8, abs(b - 245) <= 8 else { continue }
                let x = Double(px) / scale, y = Double(py) / scale
                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
            }
        }
        guard maxX >= 0 else { return nil }
        return Rect(
            x: minX,
            y: minY,
            width: maxX - minX + 1 / scale,
            height: maxY - minY + 1 / scale
        )
    }

    /// Whether a pixel carries ink. A transparent pixel carries no colour at
    /// all, however dark its channels are.
    func isInk(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && r < 160 && g < 160 && b < 160
    }

    private func pixels(in rect: Rect) -> [(x: Double, y: Double)] {
        var result: [(x: Double, y: Double)] = []
        // The rectangle is in points and the pixels are in device pixels, so
        // both ends are multiplied by the scale: a rectangle that does not
        // start at the corner used to be read a scale too far in.
        let x0 = max(0, Int(rect.x * scale)), x1 = min(width, Int((rect.x + rect.width) * Double(scale)))
        let y0 = max(0, Int(rect.y * scale)), y1 = min(height, Int((rect.y + rect.height) * Double(scale)))
        for py in y0..<max(y0, y1) {
            for px in x0..<max(x0, x1) {
                result.append((Double(px) / scale, Double(py) / scale))
            }
        }
        return result
    }

    /// Whether any pixel of the rectangle carries the green of the grid.
    func hasGreen(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isGreen(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the rectangle carries the red of a label.
    func hasRed(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isRed(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the rectangle carries ink.
    func hasInk(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isInk(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the whole image carries ink.
    func hasInkAnywhere() -> Bool {
        hasInk(in: Rect(x: 0, y: 0, width: Double(width) / Double(scale), height: Double(height) / Double(scale)))
    }

    /// The horizontal lines of green that run across the image: the top and
    /// bottom edges of the cells.
    ///
    /// The edge of a cell is the longest run of green in the image; the
    /// dashed cross inside it is much shorter.
    func borderLines() -> [Double] {
        var counts: [Int] = []
        for py in 0..<height {
            var green = 0
            for px in 0..<width {
                let offset = (py * width + px) * 4
                let r = Int(pixels[offset]), g = Int(pixels[offset + 1]), b = Int(pixels[offset + 2]), a = Int(pixels[offset + 3])
                if a > 200 && g > r && g >= b { green += 1 }
            }
            counts.append(green)
        }
        let longest = counts.max() ?? 0
        guard longest > 0 else { return [] }
        return counts.enumerated()
            .filter { $0.element >= Int(Double(longest) * 0.8) }
            .map { Double($0.offset) / Double(scale) }
    }

    /// The edges of the cells: each edge is a band of adjacent lines, and
    /// the middle of the band is the edge.
    func borderEdges() -> [Double] {
        let lines = borderLines()
        var edges: [Double] = []
        var index = 0
        while index < lines.count {
            var last = index
            while last + 1 < lines.count, lines[last + 1] - lines[last] <= 1.0 {
                last += 1
            }
            edges.append((lines[index] + lines[last]) / 2)
            index = last + 1
        }
        return edges
    }

    /// The bands of the image that carry ink, each with its top and bottom
    /// in points.
    func inkBands() -> [(top: Double, bottom: Double)] {
        var rows: [Int] = []
        for py in 0..<height {
            var ink = false
            for px in 0..<width where !ink {
                let offset = (py * width + px) * 4
                let r = Int(pixels[offset]), g = Int(pixels[offset + 1]), b = Int(pixels[offset + 2]), a = Int(pixels[offset + 3])
                if a > 200 && r < 160 && g < 160 && b < 160 { ink = true }
            }
            if ink { rows.append(py) }
        }
        var bands: [(top: Double, bottom: Double)] = []
        for row in rows {
            if let last = bands.last, row - Int(last.bottom * Double(scale)) <= 2 {
                bands.removeLast()
                bands.append((last.top, Double(row + 1) / Double(scale)))
            } else {
                bands.append((Double(row) / Double(scale), Double(row + 1) / Double(scale)))
            }
        }
        return bands
    }

    /// How many rows of the rectangle carry the red of a label.
    func redRowCount(in rect: Rect) -> Int {
        let rows = Set(pixels(in: rect).filter { isRed(x: $0.x, y: $0.y) }.map { Int($0.y * scale) })
        return rows.count
    }

    /// The bands of the rectangle that carry the red of a label, each with its
    /// top and bottom in points.
    ///
    /// Rows that are close together belong to the same mark: the strokes of a
    /// single letter are broken up by the anti-aliasing of the rendering.
    func redClusters(in rect: Rect) -> [(top: Double, bottom: Double)] {
        let rows = Set(pixels(in: rect).filter { isRed(x: $0.x, y: $0.y) }.map { Int($0.y * scale) }).sorted()
        var clusters: [(top: Double, bottom: Double)] = []
        for row in rows {
            if let last = clusters.last, row - Int(last.bottom * scale) <= 8 {
                clusters.removeLast()
                clusters.append((last.top, Double(row + 1) / scale))
            } else {
                clusters.append((Double(row) / scale, Double(row + 1) / scale))
            }
        }
        return clusters
    }
}
