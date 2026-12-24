import CoreGraphics
import Testing
@testable import HanziCore

/// The reading column is the way the app shows a text by default: the
/// characters on their own, with the pinyin under each of them.
@Suite("The reading layout")
struct ReadingLayoutTests {
    @Test("the pinyin is a little under two fifths of the character")
    func thePinyinIsSmallerThanTheCharacter() {
        let layout = WorksheetLayout.standard

        let ratio = layout.readingPinyinFontSize / layout.characterFontSize
        #expect(ratio > 0.35)
        #expect(ratio < 0.40)
    }

    @Test("the lines are further apart than a character and its pinyin")
    func theLinesAreFurtherApartThanThePinyin() {
        let layout = WorksheetLayout.standard

        // The eye pairs a syllable with its character when the gap between
        // them is smaller than the gap to the next line.
        #expect(layout.readingLineSpacing > layout.readingPinyinSpacing * 3)
    }

    @Test("the characters of a line are set close together")
    func theCharactersAreSetCloseTogether() {
        let layout = WorksheetLayout.standard

        #expect(layout.readingSpacing < layout.characterFontSize * 0.25)
        #expect(layout.readingSpacing > 0)
    }

    @Test("the reading column is narrower than the paper is wide")
    func theReadingColumnIsNarrowerThanThePaper() {
        let layout = WorksheetLayout.standard

        #expect(layout.readingColumnWidth <= layout.printableWidth)
        #expect(layout.readingColumnWidth >= 480)
    }

    @Test("the paper of the screen is warm, not white")
    func thePaperIsWarm() {
        // The page of a book is not a sheet of office paper.
        #expect(WorksheetTheme.paper != WorksheetTheme.page)
    }

    @Test("a clause is set off from the character that follows it")
    func aClauseIsSetOff() {
        let layout = WorksheetLayout.standard

        // The gap after a comma or a full stop is bigger than the gap
        // between two characters of a word.
        #expect(layout.readingClauseSpacing > layout.readingSpacing)
    }

    @Test("the lines of a page are further apart than the characters of one")
    func theLinesAreFurtherApart() {
        let layout = WorksheetLayout.standard

        #expect(layout.readingLineSpacing >= layout.characterFontSize * 0.6)
    }
}
