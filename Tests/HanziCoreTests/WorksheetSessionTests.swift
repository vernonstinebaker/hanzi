import CoreGraphics
import SwiftUI
import Testing
@testable import HanziCore
#if os(macOS)
import AppKit
#endif

@Suite("The worksheet session")
@MainActor
struct WorksheetSessionTests {
    @Test("lays the text out as a worksheet")
    func laysTheTextOut() {
        let session = WorksheetSession(text: "天下坐全", store: makeStore())

        #expect(session.worksheet?.characterCount == 4)
        #expect(session.worksheet?.groups.count == 1)
    }

    @Test("the characters keep the order of the text")
    func keepsTheOrderOfTheText() {
        let session = WorksheetSession(text: "中国半导体行业协会")

        let drawn = session.worksheet?.groups
            .flatMap(\.rows)
            .flatMap(\.cells)
            .map { String($0.character) }
            .joined()

        #expect(drawn == "中国半导体行业协会")
    }

    @Test("reads a picture into the worksheet")
    func readsAPicture() async throws {
        let session = WorksheetSession(text: "", store: makeStore())
        let renderer = ImageRenderer(
            content: Text("天下田鸟")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 700, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.worksheet?.characterCount == 4)
        #expect(session.text == "天下田鸟")
    }

    @Test("a picture is read in the order it was written")
    func aPictureIsReadInOrder() async throws {
        // The characters of a picture keep the order they are written in:
        // nothing is moved to another row to group it.
        let session = WorksheetSession(text: "")
        let renderer = ImageRenderer(
            content: Text("中国半导体行业协会")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 1000, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        let drawn = session.worksheet?.groups
            .flatMap(\.rows)
            .flatMap(\.cells)
            .map { String($0.character) }
            .joined()
        #expect(drawn == "中国半导体行业协会")
    }

    @Test("the text of a picture keeps its punctuation")
    func theTextOfAPictureKeepsItsPunctuation() async throws {
        let session = WorksheetSession(text: "")
        let renderer = ImageRenderer(
            content: Text("天下，田鸟。")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 800, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.text.contains("，"))
        #expect(session.text.contains("。"))
    }

    @Test("the Dao De Jing can be chosen")
    func choosesTheDaoDeJing() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.choose(TextLibrary.daoDeJing)

        // Every chapter is there, in order, and a chapter that is longer
        // than a sheet is cut into sheets of its own.
        #expect(session.pages.count > 81)
        #expect(session.pages[0].title == "第1章")
        #expect(session.pages.last?.title.hasPrefix("第81章") == true)
        #expect(session.index == 0)
    }

    @Test("the reader turns to the next page")
    func turnsToTheNextPage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)

        session.turnToNextPage()

        #expect(session.index == 1)
    }

    @Test("the reader stops at the last page")
    func stopsAtTheLastPage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: session.pages.count - 1)

        session.turnToNextPage()

        #expect(session.index == session.pages.count - 1)
    }

    @Test("a text can be imported from a file")
    func importsAText() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("hanzi-import-" + UUID().uuidString + ".txt")
        try "第1章\n道可道\n第2章\n不尚贤".write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        session.importText(from: url)

        #expect(session.pages.count == 2)
        #expect(session.document.pages.first?.text == "道可道")
    }

    @Test("the navigation is remembered")
    func theNavigationIsRemembered() {
        let key = "hanzi.tests." + UUID().uuidString
        let store = SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key)
        let session = WorksheetSession(text: "天下", store: store)

        session.navigation = .paged

        #expect(store.load().navigation == .paged)
    }

    @Test("the rows follow the character size")
    func theRowsFollowTheCharacterSize() throws {
        let session = WorksheetSession(text: "天下田鸟家小桥片两见江莲尖夏边校", store: makeStore())

        let wide = try #require(session.worksheet?.groups.first?.rows.first)
        #expect(wide.cells.count == 8)

        session.settings.characterSize = 32

        let narrow = try #require(session.worksheet?.groups.first?.rows.first)
        #expect(narrow.cells.count == 16)
    }

    @Test("changing the character size keeps the reading of every character")
    func changingTheSizeKeepsTheReading() throws {
        // Laying the pages out again does not read the text again: the
        // reading of every character is kept.
        let session = WorksheetSession(text: "天下田鸟家小桥片")
        let before = try #require(session.worksheet?.groups.first?.rows.first?.cells.first?.pinyin)

        session.settings.characterSize = 40

        let after = try #require(session.worksheet?.groups.first?.rows.first?.cells.first?.pinyin)
        #expect(after == before)
        #expect(after == "tiān")
    }

    @Test("the paper is remembered")
    func thePaperIsRemembered() {
        let key = "hanzi.tests." + UUID().uuidString
        let store = SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key)
        let session = WorksheetSession(text: "天下", store: store)

        session.settings.paperSize = .a5

        #expect(store.load().paperSize == .a5)
    }

    @Test("the window is named after the text, the page and the place in it")
    func theWindowIsNamedAfterTheText() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let pages = session.pages.count
        let sheets = session.pages.filter { $0.title.hasPrefix("第1章") }.count

        #expect(session.windowTitle == "道德经 · 第1章 · 1 of \(pages)")

        // The second sheet of a chapter is named for the chapter, and says
        // which sheet of how many it is, so that two sheets are never
        // mistaken for each other and a short sheet does not look cut off.
        session.turnToNextPage()

        #expect(session.windowTitle == "道德经 · 第1章（2/\(sheets)） · 2 of \(pages)")
    }

    @Test("a text that was typed is named by its first words")
    func aTypedTextIsNamedByItsFirstWords() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        // A window named after the app says nothing about what is in it.
        #expect(session.documentName == "天下")
        #expect(session.windowTitle == "天下")

        // An empty field has nothing to be named after.
        let empty = WorksheetSession(text: "", store: makeStore())
        #expect(empty.documentName == "Untitled")
    }

    @Test("the name of a typed text is its first line, cut short")
    func theNameOfATypedTextIsCutShort() {
        let session = WorksheetSession(
            text: "  天下田鸟家小桥片两见江莲尖夏边校树\n第二行",
            store: makeStore()
        )

        // Twelve characters, and the mark that says there is more.
        #expect(session.documentName == "天下田鸟家小桥片两见江莲…")
    }

    @Test("a text that is only spaces has nothing to be named after")
    func aTextOfSpacesHasNoName() {
        let session = WorksheetSession(text: "   \n  ", store: makeStore())

        #expect(session.documentName == "Untitled")
    }

    @Test("the field the reader types in is the text")
    func theFieldIsTheText() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.typedText = "天下"

        #expect(session.text == "天下")
        #expect(session.typedText == "天下")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("the text of a page can be copied")
    func theTextOfAPageCanBeCopied() {
        let session = WorksheetSession(text: "天下，田鸟。\n小桥", store: makeStore())
        let copied = CopiedText()
        let pasteboard = WorksheetPasteboard { copied.value = $0 }

        pasteboard.copy(session.pages[0].worksheet.plainText)

        // The characters and the punctuation written with them, one line of
        // the text to a line: a paragraph that fills a row of squares is
        // still one line when it is copied.
        #expect(copied.value == "天下，田鸟。\n小桥")

        let paragraph = String(repeating: "天下田鸟家小桥片", count: 3)
        let long = WorksheetSession(text: paragraph, store: makeStore())
        #expect(long.pages[0].worksheet.plainText == paragraph)
    }

    @Test("a picture that could not be brought in says so")
    func aPictureThatCouldNotBeBroughtInSaysSo() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        session.pictureCouldNotBeOpened()
        #expect(session.status.contains("could not be opened"))
        #expect(session.status.contains("unchanged"))
        #expect(session.worksheet?.characterCount == 2)

        session.pictureCouldNotBeRead()
        #expect(session.status.contains("could not be read"))
        #expect(session.status.contains("unchanged"))
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a text of many pages with no heading is named by its place in it")
    func aTextOfManyPagesIsNamedByItsPlace() throws {
        let text = String(repeating: "天下田鸟家小桥片两见江莲尖夏边校", count: 200)
        let url = try write(Data(text.utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        session.importText(from: url)
        #expect(session.pages.count > 1)
        // The name of the file is not printed on the sheets, so the title
        // does not say it twice.
        #expect(session.pages.allSatisfy { $0.title.isEmpty })

        session.go(to: 40)

        #expect(session.windowTitle == "\(url.deletingPathExtension().lastPathComponent) · 41 of \(session.pages.count)")
    }

    // MARK: - Where the reader is in the text

    @Test("the place in the text is told")
    func thePlaceInTheTextIsTold() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let pages = session.pages.count

        #expect(session.pagePosition == "Page 1 of \(pages)")

        session.turnToNextPage()

        #expect(session.pagePosition == "Page 2 of \(pages)")
    }

    @Test("a text of one page has no place to tell")
    func aTextOfOnePageHasNoPlaceToTell() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        #expect(session.pagePosition == "")
    }

    @Test("the reader turns to the first and the last page")
    func turnsToTheFirstAndTheLastPage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let last = session.pages.count - 1
        session.go(to: 10)

        session.turnToLastPage()
        #expect(session.index == last)

        session.turnToFirstPage()
        #expect(session.index == 0)
    }

    /// A store of its own, so that no two tests share their settings, and
    /// the settings of a reader are never touched.
    private func makeStore() -> SettingsStore {
        let key = "hanzi.tests." + UUID().uuidString
        return SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key)
    }

    @Test("writes the worksheet as a PDF")
    func writesAPDF() throws {
        let session = WorksheetSession(text: "天下田鸟", store: makeStore())

        let data = try #require(session.pdfData())

        #expect(String(decoding: data.prefix(5), as: UTF8.self) == "%PDF-")
    }

    // MARK: - The zoom

    @Test("the page is fitted to the window until it is zoomed")
    func thePageIsFittedUntilZoomed() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        #expect(session.settings.zoom == nil)

        session.zoomIn()
        #expect(session.settings.zoom == 1.25)

        session.zoomToActualSize()
        #expect(session.settings.zoom == 1)

        session.zoomToFit()
        #expect(session.settings.zoom == nil)
    }

    @Test("the zoom stops at the biggest and the smallest page")
    func theZoomStopsAtItsEnds() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        for _ in 0..<20 { session.zoomIn() }
        #expect(session.settings.zoom == 4)

        for _ in 0..<40 { session.zoomOut() }
        #expect(session.settings.zoom == 0.25)
    }

    @Test("a step from fit is taken from the page the reader is looking at")
    func aStepFromFitIsTakenFromTheFittedPage() {
        let session = WorksheetSession(text: "天下", store: makeStore())
        // The canvas drew the page at half its printed size to fit the
        // window: a step up from fit is a quarter bigger than what the
        // reader is looking at, not a quarter bigger than the printed page.
        session.fittedScale = 0.5

        session.zoomIn()
        #expect(session.settings.zoom == 0.625)

        session.zoomToFit()
        session.zoomOut()
        #expect(abs((session.settings.zoom ?? 0) - 0.4) < 0.0001)
    }

    @Test("a step from a zoom is taken from the zoom")
    func aStepFromAZoomIsTakenFromTheZoom() {
        let session = WorksheetSession(text: "天下", store: makeStore())
        session.fittedScale = 0.5
        session.zoomToActualSize()

        session.zoomIn()
        #expect(session.settings.zoom == 1.25)

        session.zoomOut()
        #expect(session.settings.zoom == 1)
    }

    @Test("a step from fit is taken from the printed page until the canvas has fitted one")
    func aStepFromFitWithoutACanvas() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        #expect(session.fittedScale == nil)

        session.zoomIn()
        #expect(session.settings.zoom == 1.25)
    }

    // MARK: - What the commands may offer

    @Test("a command that would do nothing is not offered")
    func aCommandThatWouldDoNothingIsNotOffered() {
        // Nothing on the page: there is nothing to turn to, nothing to
        // print and nothing to zoom.
        let empty = WorksheetSession(text: "", store: makeStore())
        let none = empty.commandAvailability
        #expect(none.canTurnToFirstPage == false)
        #expect(none.canTurnToPreviousPage == false)
        #expect(none.canTurnToNextPage == false)
        #expect(none.canTurnToLastPage == false)
        #expect(none.canPrint == false)
        #expect(none.canZoomIn == false)
        #expect(none.canZoomOut == false)
        #expect(none.canZoomToActualSize == false)
        #expect(none.canZoomToFit == false)

        // A text of one page has nowhere else to be, and can be printed.
        let one = WorksheetSession(text: "天下", store: makeStore())
        let single = one.commandAvailability
        #expect(single.canTurnToFirstPage == false)
        #expect(single.canTurnToPreviousPage == false)
        #expect(single.canTurnToNextPage == false)
        #expect(single.canTurnToLastPage == false)
        #expect(single.canPrint)
        #expect(single.canZoomIn)
    }

    @Test("the pages that can be turned to are offered, and no others")
    func thePagesThatCanBeTurnedToAreOffered() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let last = session.pages.count - 1

        // The first page: there is nowhere back to go.
        #expect(session.commandAvailability.canTurnToFirstPage == false)
        #expect(session.commandAvailability.canTurnToPreviousPage == false)
        #expect(session.commandAvailability.canTurnToNextPage)
        #expect(session.commandAvailability.canTurnToLastPage)

        session.go(to: 10)

        #expect(session.commandAvailability.canTurnToFirstPage)
        #expect(session.commandAvailability.canTurnToPreviousPage)
        #expect(session.commandAvailability.canTurnToNextPage)
        #expect(session.commandAvailability.canTurnToLastPage)

        // The last page: there is nowhere on to go.
        session.go(to: last)

        #expect(session.commandAvailability.canTurnToFirstPage)
        #expect(session.commandAvailability.canTurnToPreviousPage)
        #expect(session.commandAvailability.canTurnToNextPage == false)
        #expect(session.commandAvailability.canTurnToLastPage == false)
    }

    @Test("tone colours are offered only when there is pinyin to colour")
    func toneColoursAreOfferedOnlyWithPinyin() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        #expect(session.settings.showsPinyin)
        #expect(session.commandAvailability.canColourPinyinByTone)

        session.settings.showsPinyin = false

        #expect(session.commandAvailability.canColourPinyinByTone == false)
    }

    @Test("a zoom command is offered only when it would change the page")
    func aZoomCommandIsOfferedOnlyWhenItWouldChangeThePage() {
        let session = WorksheetSession(text: "天下", store: makeStore())
        session.fittedScale = 0.5

        // Fitted: the page can be made bigger or smaller, it is not yet the
        // size it is printed at, and it is already fitted.
        #expect(session.commandAvailability.canZoomIn)
        #expect(session.commandAvailability.canZoomOut)
        #expect(session.commandAvailability.canZoomToActualSize)
        #expect(session.commandAvailability.canZoomToFit == false)

        session.zoomIn()

        #expect(session.commandAvailability.canZoomToFit)
        #expect(session.commandAvailability.canZoomToActualSize)

        session.zoomToActualSize()

        #expect(session.commandAvailability.canZoomToActualSize == false)

        // The biggest page there is: a step up changes nothing, and the
        // command that would do it is not offered.
        for _ in 0..<20 { session.zoomIn() }
        #expect(session.settings.zoom == 4)
        #expect(session.commandAvailability.canZoomIn == false)
        session.zoomIn()
        #expect(session.settings.zoom == 4)

        // The smallest page there is.
        for _ in 0..<40 { session.zoomOut() }
        #expect(session.settings.zoom == 0.25)
        #expect(session.commandAvailability.canZoomOut == false)
        session.zoomOut()
        #expect(session.settings.zoom == 0.25)
    }

    @Test("what is offered is the same for the same text and place")
    func whatIsOfferedIsTheSameForTheSameTextAndPlace() {
        // The menus are told what a window offers, and they are told again
        // only when it changes: two windows that offer the same things must
        // say the same.
        let one = WorksheetSession(text: "天下", store: makeStore())
        let other = WorksheetSession(text: "天下", store: makeStore())

        #expect(one.commandAvailability == other.commandAvailability)

        other.zoomIn()

        #expect(one.commandAvailability != other.commandAvailability)
    }

    // MARK: - The files a reader brings in

    @Test("a file is known by its extension")
    func aFileIsKnownByItsExtension() {
        #expect(TextImporter.kind(of: URL(fileURLWithPath: "/tmp/a.pdf")) == .pdf)
        #expect(TextImporter.kind(of: URL(fileURLWithPath: "/tmp/a.DOCX")) == .word)
        #expect(TextImporter.kind(of: URL(fileURLWithPath: "/tmp/a.jpg")) == .image)
        #expect(TextImporter.kind(of: URL(fileURLWithPath: "/tmp/a.txt")) == .text)
    }

    @Test("a PDF is opened and the Chinese in it read")
    func aPDFIsOpened() async throws {
        let written = WorksheetSession(text: "天下田鸟", store: makeStore())
        let data = try #require(written.pdfData())
        let url = try write(data, as: "pdf")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 4)
        #expect(session.document.title == url.deletingPathExtension().lastPathComponent)
    }

    @Test("a text file is opened as it was written")
    func aTextFileIsOpened() async throws {
        let url = try write(Data("天下田鸟家小桥片".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 8)
    }

    @Test("one page read from a file is said in the singular")
    func onePageIsSaidInTheSingular() async throws {
        let url = try write(Data("天下田鸟".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)

        #expect(session.pages.count == 1)
        #expect(session.status == "Read 1 page from \(url.lastPathComponent).")
    }

    @Test("many pages read from a file are said in the plural")
    func manyPagesAreSaidInThePlural() async throws {
        let text = String(repeating: "天下田鸟家小桥片两见江莲尖夏边校", count: 200)
        let url = try write(Data(text.utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)

        #expect(session.pages.count > 1)
        #expect(session.status == "Read \(session.pages.count) pages from \(url.lastPathComponent).")
    }

    @Test("one character read from a picture is said in the singular")
    func oneCharacterIsSaidInTheSingular() async throws {
        let session = WorksheetSession(text: "", store: makeStore())
        let renderer = ImageRenderer(
            content: Text("天")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 300, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.worksheet?.characterCount == 1)
        #expect(session.status == "Read 1 character from the picture.")
    }

    @Test("many characters read from a picture are said in the plural")
    func manyCharactersAreSaidInThePlural() async throws {
        let session = WorksheetSession(text: "", store: makeStore())
        let renderer = ImageRenderer(
            content: Text("天下田鸟")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 700, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.worksheet?.characterCount == 4)
        #expect(session.status == "Read 4 characters from the picture.")
    }

    // MARK: - What the app says about what was typed

    @Test("typed text with no Chinese in it says so, and what to do")
    func typedTextWithNoChineseSaysSo() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        session.type("Hello, world! 🙂 。，！")

        #expect(session.status == "No Chinese characters were found in what you typed. Paste Chinese text, or choose one of the built-in texts.")
    }

    @Test("text that is only Chinese says nothing")
    func textThatIsOnlyChineseSaysNothing() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.type("天下，田鸟。")

        #expect(session.status == "")
    }

    @Test("words that are not Chinese are said to have been left out")
    func wordsThatAreNotChineseAreSaidToBeLeftOut() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.type("Hello 天下 world")

        #expect(session.status == "Only the Chinese characters are shown; the rest of what you typed was left out.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("the note about what was left out goes when only Chinese is typed")
    func theNoteAboutWhatWasLeftOutGoes() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.type("Hello 天下")
        #expect(session.status == "Only the Chinese characters are shown; the rest of what you typed was left out.")

        session.type("天下田鸟")
        #expect(session.status == "")
    }

    @Test("an empty field says nothing")
    func anEmptyFieldSaysNothing() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        session.type("")

        #expect(session.status == "")
    }

    @Test("the message goes when Chinese is typed")
    func theMessageGoesWhenChineseIsTyped() {
        let session = WorksheetSession(text: "", store: makeStore())

        session.type("Hello")
        #expect(session.status == "No Chinese characters were found in what you typed. Paste Chinese text, or choose one of the built-in texts.")

        session.type("天下")
        #expect(session.status == "")
    }

    @Test("the news of a file does not stay while something else is typed")
    func theNewsOfAFileDoesNotStay() async throws {
        let url = try write(Data("天下田鸟".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)
        #expect(session.status.hasPrefix("Read "))

        session.type("天下田鸟家小桥片")

        #expect(session.status == "")
    }

    // MARK: - The access to a file the reader picked

    @Test("a file the reader picked is asked for, and given back")
    func aFileIsAskedForAndGivenBack() async throws {
        let url = try write(Data("天下田鸟".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }
        let access = SpyFileAccess()
        let session = WorksheetSession(text: "", store: makeStore(), fileAccess: access.fileAccess)

        await session.open(file: url)

        #expect(access.begun == [url])
        #expect(access.ended == [url])
        #expect(session.worksheet?.characterCount == 4)
    }

    @Test("the access is given back when the file cannot be read")
    func theAccessIsGivenBackWhenTheFileCannotBeRead() async throws {
        let url = URL(fileURLWithPath: "/tmp/hanzi-not-there-\(UUID().uuidString).txt")
        let access = SpyFileAccess()
        let session = WorksheetSession(text: "", store: makeStore(), fileAccess: access.fileAccess)

        await session.open(file: url)

        #expect(access.begun == [url])
        #expect(access.ended == [url])
        #expect(session.status.contains(url.lastPathComponent))
    }

    @Test("access that was not granted is not given back, and the file is read all the same")
    func accessThatWasNotGrantedIsNotGivenBack() async throws {
        let url = try write(Data("天下田鸟".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }
        let access = SpyFileAccess(grants: false)
        let session = WorksheetSession(text: "", store: makeStore(), fileAccess: access.fileAccess)

        await session.open(file: url)

        #expect(access.begun == [url])
        #expect(access.ended.isEmpty)
        // A file that needs no access is read whether or not the app asked
        // for one, so asking must never stand between the reader and a file
        // the app can already read.
        #expect(session.worksheet?.characterCount == 4)
    }

    // MARK: - What the app says when something cannot be read

    @Test("a file with no Chinese in it says what to do, and leaves the page as it was")
    func aFileWithNoChineseSaysWhatToDo() async throws {
        let url = try write(Data("Hello, world!".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "No Chinese characters were found in \(url.lastPathComponent). Choose a file with Chinese text in it. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("an empty file says what to do, and leaves the page as it was")
    func anEmptyFileSaysWhatToDo() async throws {
        let url = try write(Data(), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "\(url.lastPathComponent) is empty. Choose a file with text in it. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a file that is not text says what Hanzi reads")
    func aFileThatIsNotTextSaysWhatHanziReads() async throws {
        let url = try write(Data([0x00, 0x01, 0x02, 0x00]), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "\(url.lastPathComponent) is not a text file Hanzi can read. Hanzi reads text files, PDFs and pictures. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a file that is not there says what to do")
    func aFileThatIsNotThereSaysWhatToDo() async {
        let url = URL(fileURLWithPath: "/tmp/hanzi-not-there-\(UUID().uuidString).txt")

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "\(url.lastPathComponent) could not be opened. Check that the file is still there, then try again. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a file that is not a picture says what to do")
    func aFileThatIsNotAPictureSaysWhatToDo() async throws {
        let url = try write(Data("天下田鸟".utf8), as: "png")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "That file is not a picture. Choose a picture, a PDF or a text file. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a picture file that cannot be opened says what to do")
    func aPictureFileThatCannotBeOpenedSaysWhatToDo() async {
        let url = URL(fileURLWithPath: "/tmp/hanzi-not-there-\(UUID().uuidString).png")

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "That file could not be opened. Check that the file is still there, then try again. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    @Test("a picture with no Chinese in it says what to do, and leaves the page as it was")
    func aPictureWithNoChineseSaysWhatToDo() async throws {
        let session = WorksheetSession(text: "天下", store: makeStore())
        let renderer = ImageRenderer(
            content: Text("English only")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 700, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.status == "No Chinese characters were found in that picture. Take a clearer photo, or type the text instead. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }

    #if os(iOS)
    @Test("a Word document says how to open it on the phone")
    func aWordDocumentSaysHowToOpenIt() async throws {
        let url = try write(Data("not a Word document".utf8), as: "docx")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "天下", store: makeStore())
        await session.open(file: url)

        #expect(session.status == "Word documents are read on the Mac: \(url.lastPathComponent) was not opened. Save it as a PDF or as a text file and open that here. The text on the page is unchanged.")
        #expect(session.worksheet?.characterCount == 2)
    }
    #endif

    #if os(macOS)
    @Test("a Word document is opened and the Chinese in it read")
    func aWordDocumentIsOpened() async throws {
        let attributed = NSAttributedString(string: "天下田鸟家小桥片")
        let data = try attributed.data(
            from: NSRange(location: 0, length: attributed.length),
            documentAttributes: [.documentType: NSAttributedString.DocumentType.docFormat]
        )
        let url = try write(data, as: "doc")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = WorksheetSession(text: "", store: makeStore())
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 8)
    }
    #endif


    // MARK: - What the canvas is asked to show

    @Test("turning to a page asks the canvas to show that page")
    func turningToAPageAsksTheCanvasToShowIt() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.scrollRequest

        session.go(to: 3)

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 3)
    }

    @Test("the page at the top of the canvas is followed, and the canvas is not asked to scroll")
    func followingTheScrollDoesNotAskForAScroll() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.scrollRequest

        session.follow(5)

        #expect(session.index == 5)
        #expect(session.scrollRequest == before)
    }

    // MARK: - A canvas that has just been made

    @Test("a text that is chosen is a canvas that has just been made")
    func aChosenTextMakesANewCanvas() {
        let session = WorksheetSession(text: "天下田鸟", store: makeStore())
        let before = session.textGeneration

        session.choose(TextLibrary.daoDeJing)

        #expect(session.textGeneration == before + 1)
    }

    @Test("text that is typed is a canvas that has just been made")
    func typedTextMakesANewCanvas() {
        let session = WorksheetSession(text: "天下田鸟", store: makeStore())
        let before = session.textGeneration

        session.type("天下")

        #expect(session.textGeneration == before + 1)
    }

    @Test("laying the pages out again keeps the canvas")
    func layingThePagesOutAgainKeepsTheCanvas() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.textGeneration

        session.settings.paperSize = .a5

        #expect(session.textGeneration == before)
    }

    @Test("a zoom keeps the canvas")
    func aZoomKeepsTheCanvas() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.textGeneration

        session.zoomIn()

        #expect(session.textGeneration == before)
    }

    @Test("showing the pages another way keeps the canvas")
    func showingThePagesAnotherWayKeepsTheCanvas() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.textGeneration

        session.settings.navigation = .paged

        #expect(session.textGeneration == before)
    }

    @Test("a text that is chosen is shown from its first page")
    func aChosenTextIsShownFromItsFirstPage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 40)
        let before = session.scrollRequest

        session.choose(TextLibrary.daoDeJing)

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 0)
    }

    @Test("a text that is typed is shown from its first page")
    func aTypedTextIsShownFromItsFirstPage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 40)
        let before = session.scrollRequest

        session.type("天下")

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 0)
    }

    @Test("laying the pages out again asks for the page the reader was on")
    func layingThePagesOutAgainAsksForThePageTheReaderWasOn() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        session.settings.paperSize = .a5

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == session.index)
    }

    @Test("showing the pages another way asks for the page being read")
    func showingThePagesAnotherWayAsksForThePageBeingRead() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        session.settings.navigation = .paged

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 10)
    }

    @Test("a zoom asks for the page being read")
    func aZoomAsksForThePageBeingRead() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        session.zoomIn()

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 10)
    }

    @Test("a zoom the reader sets asks for the page being read")
    func aZoomTheReaderSetsAsksForThePageBeingRead() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        session.settings.zoom = 2

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 10)
    }

    @Test("a zoom that does not change asks for nothing")
    func aZoomThatDoesNotChangeAsksForNothing() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        session.zoomToActualSize()
        let before = session.scrollRequest

        session.zoomToActualSize()

        #expect(session.scrollRequest == before)
        #expect(session.scrollTarget == 10)
    }

    @Test("a page shown as a worksheet or to read asks for the page being read")
    func aPageShownAnotherWayAsksForThePageBeingRead() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        // The text of a page is cut another way when it is shown as a
        // worksheet, so the same place in the scroll is another page.
        session.settings.showsGrid.toggle()

        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 10)
    }

    @Test("a setting that does not lay the sheets out again asks for nothing")
    func aSettingThatDoesNotLayTheSheetsOutAgainAsksForNothing() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        session.go(to: 10)
        let before = session.scrollRequest

        session.settings.showsPinyin.toggle()

        #expect(session.scrollRequest == before)
        #expect(session.scrollTarget == 10)
    }

    @Test("the buttons of the bar ask for the page they turn to")
    func theButtonsOfTheBarAskForThePage() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)
        let before = session.scrollRequest

        session.turnToNextPage()
        #expect(session.scrollRequest == before + 1)
        #expect(session.scrollTarget == 1)

        session.turnToLastPage()
        #expect(session.scrollTarget == session.pages.count - 1)

        session.turnToFirstPage()
        #expect(session.scrollTarget == 0)
    }

    @Test("a page the text does not have is not followed")
    func aPageTheTextDoesNotHaveIsNotFollowed() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        session.follow(9)

        #expect(session.index == 0)
    }

    /// What the app asked for and gave back, so that a test can see it.
    private final class SpyFileAccess: @unchecked Sendable {
        private let lock = NSLock()
        private var begunURLs: [URL] = []
        private var endedURLs: [URL] = []
        private let grants: Bool

        init(grants: Bool = true) {
            self.grants = grants
        }

        var begun: [URL] { lock.withLock { begunURLs } }
        var ended: [URL] { lock.withLock { endedURLs } }

        var fileAccess: FileAccess {
            FileAccess(
                begin: { [self] url in
                    lock.withLock { begunURLs.append(url) }
                    return grants
                },
                end: { [self] url in
                    lock.withLock { endedURLs.append(url) }
                }
            )
        }
    }

    /// What a test copied, when it copied to a pasteboard of its own.
    private final class CopiedText {
        var value: String?
    }

    /// Writes a file to a place of its own, and takes it away afterwards.
    private func write(_ data: Data, as ext: String) throws -> URL {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("hanzi-tests-" + UUID().uuidString)
            .appendingPathExtension(ext)
        try data.write(to: url)
        return url
    }
}
