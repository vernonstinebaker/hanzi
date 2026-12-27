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

    @Test("the pinyin of the reading column is never smaller than 11 pt")
    func thePinyinIsNeverSmallerThanElevenPoints() {
        // The smallest character there is: the pinyin under it is a third of
        // the character, which is smaller than a reader can read.
        let smallest = WorksheetLayout(
            paperSize: .a4,
            characterSize: WorksheetLayout.characterSizeRange.lowerBound
        )
        #expect(smallest.characterFontSize * 0.38 < 11)
        #expect(smallest.onPaper.readingPinyinFontSize >= 11)

        // The floor belongs to the paper: a page drawn at half its size is
        // drawn at half its floor, so the sheet on the screen is the sheet
        // that is printed.
        let half = smallest.drawn(at: 0.5)
        #expect(abs(half.readingPinyinFontSize - 5.5) < 0.001)

        // A character of the standard size is already above the floor.
        #expect(WorksheetLayout.standard.readingPinyinFontSize > 11)
    }

    @Test("a unit of the reading column is as wide as its syllable")
    func aUnitIsAsWideAsItsSyllable() {
        let layout = WorksheetLayout.standard

        // A short syllable fits under its character.
        #expect(layout.readingUnitWidth(trailing: "", pinyin: "a") == layout.characterFontSize)

        // A long one does not: the unit is as wide as the syllable, so that
        // the syllable is written at its size and not shrunk to fit.
        let long = layout.readingUnitWidth(trailing: "", pinyin: "zhuāng")
        #expect(long > layout.characterFontSize)
        #expect(long == layout.readingPinyinFontSize * WorksheetLayout.pinyinWidth(inLetters: 6))

        // The punctuation written with the character is still counted.
        #expect(layout.readingUnitWidth(trailing: "，", pinyin: "a") > layout.characterFontSize)
    }

    @Test("the width of a syllable is known without measuring it")
    func theWidthOfASyllableIsKnown() {
        // The syllables measured in the rounded face of the system: five
        // letters are 2.74 of the size they are drawn at at most, and six
        // are 3.24 at most.
        #expect(WorksheetLayout.pinyinWidth(inLetters: 0) == 0)
        #expect(WorksheetLayout.pinyinWidth(inLetters: 5) >= 2.74)
        #expect(WorksheetLayout.pinyinWidth(inLetters: 6) >= 3.24)
        #expect(WorksheetLayout.pinyinWidth(inLetters: 1) < 1)

        for letters in 1...8 {
            #expect(WorksheetLayout.pinyinWidth(inLetters: letters) > WorksheetLayout.pinyinWidth(inLetters: letters - 1))
        }
    }

    @Test("a row of the reading column is cut by the width of its syllables")
    func aRowIsCutByTheWidthOfItsSyllables() {
        let layout = WorksheetLayout(paperSize: .a4).onPaper
        let cells = WorksheetBuilder().lines(of: PinyinResolver().annotate("窗庄双光床况逛框筐撞桩霜创疮闯爽皇黄"))[0]

        // Every syllable here is wider than the character it belongs to.
        for cell in cells {
            #expect(cell.pinyin.count >= 5, "\(cell.character) is \(cell.pinyin)")
            #expect(layout.readingUnitWidth(trailing: cell.trailing, pinyin: cell.pinyin) > layout.characterFontSize)
        }

        let rows = layout.readingRows(of: cells)
        #expect(rows.count >= 2)

        // No row is wider than the column.
        for row in rows {
            let width = row.enumerated().reduce(0.0) { total, entry in
                total + layout.readingUnitWidth(trailing: entry.element.trailing, pinyin: entry.element.pinyin)
                    + (entry.offset == 0 ? 0 : layout.readingSpacing)
            }
            #expect(width <= layout.readingColumnWidthOnPaper)
        }

        // And every row holds fewer of them than it would if every syllable
        // were as narrow as its character.
        let asNarrowAsTheCharacters = Int(layout.readingColumnWidthOnPaper / (layout.characterFontSize + layout.readingSpacing))
        #expect(asNarrowAsTheCharacters >= 11)
        #expect(rows.allSatisfy { $0.count < asNarrowAsTheCharacters })
    }
}
