import Foundation
import Testing
@testable import HanziCore

@Suite("SyllableDecomposer")
struct SyllableDecomposerTests {
    @Test("splits an initial from a compound final")
    func splitsInitialAndFinal() {
        let syllable = SyllableDecomposer.syllable(from: "tiān")
        #expect(syllable?.initial == "t")
        #expect(syllable?.final == "ian")
        #expect(syllable?.tone == 1)
        #expect(syllable?.medial == "i")
    }

    @Test("reads the tone off the vowel mark")
    func readsTone() {
        #expect(SyllableDecomposer.plainSyllable("mā").tone == 1)
        #expect(SyllableDecomposer.plainSyllable("má").tone == 2)
        #expect(SyllableDecomposer.plainSyllable("mǎ").tone == 3)
        #expect(SyllableDecomposer.plainSyllable("mà").tone == 4)
        // An unmarked syllable is the neutral tone.
        #expect(SyllableDecomposer.plainSyllable("ma").tone == 0)
    }

    @Test("treats y and w as a zero initial")
    func zeroInitials() {
        #expect(SyllableDecomposer.syllable(from: "yī")?.initial == "")
        #expect(SyllableDecomposer.syllable(from: "yī")?.final == "i")
        #expect(SyllableDecomposer.syllable(from: "wǒ")?.final == "uo")
        #expect(SyllableDecomposer.syllable(from: "yǒu")?.final == "iou")
    }

    @Test("reads u after j q x as ü")
    func jqxUIsUmlaut() {
        #expect(SyllableDecomposer.syllable(from: "jú")?.final == "ü")
        #expect(SyllableDecomposer.syllable(from: "qù")?.final == "ü")
        #expect(SyllableDecomposer.syllable(from: "xū")?.final == "ü")
        // j q x keep their initial.
        #expect(SyllableDecomposer.syllable(from: "jú")?.initial == "j")
    }

    @Test("expands the clipped finals")
    func clippedFinals() {
        #expect(SyllableDecomposer.syllable(from: "liù")?.final == "iou")
        #expect(SyllableDecomposer.syllable(from: "duì")?.final == "uei")
        #expect(SyllableDecomposer.syllable(from: "chūn")?.final == "uen")
    }

    @Test("files a syllable under the group its final opens with")
    func groups() {
        #expect(SyllableDecomposer.syllable(from: "tiān")?.group == .i)
        #expect(SyllableDecomposer.syllable(from: "zuò")?.group == .u)
        #expect(SyllableDecomposer.syllable(from: "quán")?.group == .ü)
        // A final with no medial forms the plain group.
        #expect(SyllableDecomposer.syllable(from: "mā")?.group == .plain)
    }
}

@Suite("PinyinTable")
struct PinyinTableTests {
    @Test("loads the embedded table")
    func loadsTable() {
        let table = PinyinTable.shared
        #expect(!table.syllables.isEmpty)
        #expect(table.syllables.count == PinyinTableData.syllableCount)
    }

    @Test("finds the readings of a character")
    func findsReadings() {
        let table = PinyinTable.shared
        let readings = table.readings(forCharacter: "天")
        #expect(readings.first?.spelling == "tiān")
        #expect(readings.first?.initial == "t")
        #expect(readings.first?.final == "ian")
    }

    @Test("lists a polyphonic character's alternatives, most common first")
    func polyphonicAlternatives() {
        let table = PinyinTable.shared
        let readings = table.readings(forCharacter: "行")
        #expect(readings.count > 1)
        #expect(readings.first?.spelling == "xíng")
        #expect(readings.contains { $0.spelling == "háng" })
    }

    @Test("returns nothing for a character outside the table")
    func unknownCharacter() {
        let table = PinyinTable.shared
        #expect(table.readings(forCharacter: "A").isEmpty)
        #expect(table.readings(forCharacter: "🙂").isEmpty)
    }
}
