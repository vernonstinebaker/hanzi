import Testing
@testable import HanziCore

@Suite("The text library")
struct TextDocumentTests {
    @Test("a text is split into pages at its chapter headings")
    func splitsAtChapterHeadings() throws {
        let document = TextDocument.make(
            id: "test",
            title: "Test",
            text: "第1章\n道可道\n第2章\n天下皆知美\n第3章\n不尚贤"
        )

        #expect(document.pages.count == 3)

        let first = try #require(document.pages.first)
        let last = try #require(document.pages.last)
        #expect(first.title == "第1章")
        #expect(first.text == "道可道")
        #expect(last.text == "不尚贤")
    }

    @Test("a text with no headings is one page")
    func aTextWithNoHeadingsIsOnePage() {
        let document = TextDocument.make(id: "test", title: "Test", text: "天下田鸟家小桥片")

        #expect(document.pages.count == 1)
        #expect(document.pages[0].text == "天下田鸟家小桥片")
        // The page carries no heading of its own. The name of a text is not
        // a heading of its pages: a file that was opened would otherwise
        // print its name at the top of every sheet.
        #expect(document.pages[0].title.isEmpty)
    }

    @Test("the name of a file is not printed as a heading")
    func theNameOfAFileIsNotAHeading() throws {
        let document = TextDocument.make(id: "long.txt", title: "long", text: "天下田鸟家小桥片")

        let page = try #require(document.pages.first)
        #expect(page.title.isEmpty)
        #expect(document.title == "long")
    }

    @Test("the Dao De Jing has eighty-one chapters")
    func theDaoDeJingHasEightyOneChapters() {
        #expect(TextLibrary.daoDeJing.pages.count == 81)
    }

    @Test("the Dao De Jing begins with 道可道 and ends with 信言不美")
    func theDaoDeJingBeginsAndEnds() {
        let pages = TextLibrary.daoDeJing.pages

        #expect(pages.first?.text.hasPrefix("道可道") == true)
        #expect(pages.last?.text.hasPrefix("信言不美") == true)
    }

    @Test("every chapter of the Dao De Jing is named")
    func everyChapterIsNamed() {
        #expect(TextLibrary.daoDeJing.pages.first?.title == "第1章")
        #expect(TextLibrary.daoDeJing.pages.last?.title == "第81章")
    }

    @Test("the Dao De Jing is one of the built-in texts")
    func theDaoDeJingIsBuiltIn() {
        #expect(TextLibrary.builtIn.map(\.id) == ["dao-de-jing"])
    }
}
