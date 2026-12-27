import CoreGraphics
import PDFKit
import Testing
@testable import HanziCore

/// A page is a sheet of paper: however long the text is, no sheet is taller
/// than the paper it is printed on, and the sheet on the screen is the sheet
/// that comes out of the printer.
@Suite("The sheets of a text")
@MainActor
struct WorksheetPaginationTests {
    /// A text of a hundred characters, all different enough to be counted.
    private static let longText = String(repeating: "天地玄黄宇宙洪荒日月盈昃辰宿列张寒来暑往秋收冬藏闰余成岁律吕调阳云腾致雨露结为霜金生丽水玉出昆冈剑号巨阙珠称夜光", count: 2)
        + "果珍李柰菜重芥姜海咸河淡鳞潜羽翔龙师火帝鸟官人皇始制文字乃服衣裳"

    /// A session with the settings a reader starts with, and a store of its
    /// own so that one test cannot change the settings of another.
    private func session(_ text: String) -> WorksheetSession {
        let defaults = UserDefaults(suiteName: "hanzi.pagination.\(UUID().uuidString)")!
        return WorksheetSession(text: text, store: SettingsStore(defaults: defaults))
    }

    @Test("a sheet that carries a heading holds fewer rows")
    func aHeadingTakesRoom() {
        let layout = WorksheetLayout(paperSize: .a4)

        #expect(layout.rowsPerPageAfterHeading < layout.rowsPerPage)
        // Every row of a headed sheet still fits on the paper.
        let used = layout.headingHeight
            + CGFloat(layout.rowsPerPageAfterHeading) * layout.rowHeight
        #expect(used <= layout.paperSize.height - layout.margin * 2)
    }

    @Test("a text that fits on one sheet is one page")
    func aShortTextIsOnePage() {
        let session = session("天下田鸟家小桥片")

        #expect(session.pages.count == 1)
        #expect(session.pages[0].worksheet.groups[0].rows.count == 1)
    }

    @Test("a long text is cut into sheets")
    func aLongTextIsCutIntoSheets() {
        let session = session(Self.longText)
        let layout = session.layout

        #expect(session.pages.count > 1)
        for page in session.pages {
            let rows = page.worksheet.groups[0].rows.count
            #expect(rows <= layout.rowsPerPage)
        }
    }

    @Test("the first sheet of a titled text holds what fits under its heading")
    func theFirstSheetFitsUnderItsHeading() {
        let document = TextDocument.make(id: "t", title: "T", text: "第1章\n" + Self.longText)
        let session = session("")
        session.choose(document)

        let first = session.pages[0]
        #expect(first.title == "第1章")
        #expect(first.worksheet.groups[0].rows.count <= session.layout.rowsPerPageAfterHeading)
    }

    @Test("no character is lost or written twice")
    func noCharacterIsLost() {
        let session = session(Self.longText)

        let drawn = session.pages
            .flatMap { $0.worksheet.groups }
            .flatMap(\.rows)
            .flatMap(\.cells)
            .map { String($0.character) }
            .joined()

        #expect(drawn == Self.longText)
    }

    @Test("the sheets of a text are told apart by their titles")
    func theSheetsAreToldApart() {
        let document = TextDocument.make(id: "t", title: "T", text: "第1章\n" + Self.longText)
        let session = session("")
        session.choose(document)

        #expect(session.pages.count > 1)
        #expect(session.pages[0].title == "第1章")
        #expect(session.pages[1].title != session.pages[0].title)
    }

    @Test("the heading of a continued sheet says which sheet of how many it is")
    func theHeadingOfAContinuedSheetSaysWhich() throws {
        let document = TextDocument.make(id: "t", title: "T", text: "第1章\n" + Self.longText)
        let session = session("")
        session.choose(document)

        let sheets = session.pages.filter { $0.title.hasPrefix("第1章") }
        #expect(sheets.count > 1)
        #expect(sheets[0].title == "第1章")
        #expect(sheets[1].title == "第1章（2/\(sheets.count)）")
        #expect(sheets.last?.title == "第1章（\(sheets.count)/\(sheets.count)）")
    }

    @Test("a text with no heading of its own carries none on any sheet")
    func aTextWithNoHeadingCarriesNone() {
        let session = session(Self.longText)

        #expect(session.pages.count > 1)
        #expect(session.pages.allSatisfy { $0.title.isEmpty })
    }

    @Test("the printed document has a page for every sheet")
    func thePrintedDocumentHasAPageForEverySheet() throws {
        let session = session(Self.longText)

        let data = try #require(session.pdfData())
        let document = try #require(PDFDocument(data: data))

        #expect(document.pageCount == session.pages.count)
    }

    @Test("a sheet of reading text is no taller than the paper")
    func aReadingSheetFitsThePaper() {
        let session = session(Self.longText)
        let layout = session.layout

        for page in session.pages {
            let height = layout.readingSheetRoom(isTitled: !page.title.isEmpty) + layout.readingHeight(of: page.worksheet)
            #expect(height <= layout.paperSize.height)
        }
    }

    @Test("a sheet holds no more reading text than fits beside its squares")
    func aSheetHoldsNoMoreReadingTextThanFits() {
        // Every character carries a comma, so a row of the worksheet is wide
        // enough to take two rows of the reading column: the reading text is
        // what ends the sheet, not the number of rows.
        let text = String(repeating: "天，地，玄，黄，", count: 15)
        let session = session(text)
        let layout = session.layout

        #expect(session.pages.count > 1)
        for page in session.pages {
            let height = layout.readingSheetRoom(isTitled: !page.title.isEmpty) + layout.readingHeight(of: page.worksheet)
            #expect(height <= layout.paperSize.height)
        }
    }

    @Test("a line does not end with one character standing alone")
    func aLineDoesNotEndWithOneCharacter() {
        let layout = WorksheetLayout(paperSize: .a4).onPaper
        let builder = WorksheetBuilder()
        // Thirteen characters: twelve fill the first row and one is left
        // standing alone on the second.
        let text = "天下田鸟家小桥片两见江莲尖"
        let cells = builder.lines(of: PinyinResolver().annotate(text))[0]

        let rows = layout.readingRows(of: cells)

        #expect(rows.count >= 2)
        #expect((rows.last?.count ?? 0) >= 2)
        // Nothing is lost, and no row is wider than the column.
        #expect(rows.flatMap { $0 }.count == cells.count)
        for row in rows {
            let width = row.enumerated().reduce(0.0) { total, entry in
                total + layout.readingUnitWidth(trailing: entry.element.trailing, pinyin: entry.element.pinyin)
                    + (entry.offset == 0 ? 0 : layout.readingSpacing)
            }
            #expect(width <= layout.readingColumnWidthOnPaper)
        }
    }

    @Test("a text chosen from the library empties the field the reader types in")
    func aChosenTextEmptiesTheField() {
        let session = session("天下田鸟")
        session.choose(TextLibrary.daoDeJing)

        // The field held the text the reader typed, which is not the text
        // now on the page, and the document is still the one chosen.
        #expect(session.text.isEmpty)
        #expect(session.document.title == "道德经")
        #expect(session.pages.isEmpty == false)

        // Typing puts the reader's own text back on the page.
        session.type("天下")
        #expect(session.pages.count == 1)
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("the reader keeps their place when the paper changes")
    func theReaderKeepsTheirPlace() {
        let session = session(Self.longText)
        session.go(to: session.pages.count - 1)
        let character = session.pages[session.index].worksheet.groups[0].rows[0].cells[0].character

        session.settings.paperSize = .a5

        let page = session.pages[session.index]
        let drawn = page.worksheet.groups.flatMap(\.rows).flatMap(\.cells).map(\.character)
        #expect(drawn.contains(character))
    }
}
