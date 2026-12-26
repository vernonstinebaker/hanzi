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

    @Test("the window is named after the text and the page")
    func theWindowIsNamedAfterTheText() {
        let session = WorksheetSession(text: "", store: makeStore())
        session.choose(TextLibrary.daoDeJing)

        #expect(session.windowTitle == "道德经 · 第1章")

        // The second sheet of a chapter is named for the chapter and the
        // sheet, so that two sheets are never mistaken for each other.
        session.turnToNextPage()

        #expect(session.windowTitle == "道德经 · 第1章（2）")
    }

    @Test("a text that was typed has no name of its own")
    func aTypedTextHasNoName() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        #expect(session.windowTitle == "Untitled Document")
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

    @Test("typed text with no Chinese in it says so")
    func typedTextWithNoChineseSaysSo() {
        let session = WorksheetSession(text: "天下", store: makeStore())

        session.type("Hello, world! 🙂 。，！")

        #expect(session.status == "No Chinese characters were found in what you typed.")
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
        #expect(session.status == "No Chinese characters were found in what you typed.")

        session.type("Hello 天下")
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

    /// Writes a file to a place of its own, and takes it away afterwards.
    private func write(_ data: Data, as ext: String) throws -> URL {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("hanzi-tests-" + UUID().uuidString)
            .appendingPathExtension(ext)
        try data.write(to: url)
        return url
    }
}
