import Testing
@testable import HanziCore

/// What a screen reader says for a character and the pinyin written under
/// it.
///
/// Without a label of its own, a screen reader reads the character and the
/// pinyin as two strings that have nothing to do with each other.
@Suite("What a screen reader says")
struct WorksheetAccessibilityTests {
    @Test("a character is read with its pinyin and its tone")
    func aCharacterIsReadWithItsPinyinAndItsTone() {
        let label = WorksheetAccessibility.label(for: cell("天", pinyin: "tiān"))

        #expect(label.contains("天"))
        #expect(label.contains("tiān"))
        #expect(label.contains("first tone"))
    }

    @Test("the tones are named")
    func theTonesAreNamed() {
        #expect(WorksheetAccessibility.toneName(1) == "first tone")
        #expect(WorksheetAccessibility.toneName(2) == "second tone")
        #expect(WorksheetAccessibility.toneName(3) == "third tone")
        #expect(WorksheetAccessibility.toneName(4) == "fourth tone")
        #expect(WorksheetAccessibility.toneName(0) == "neutral tone")
    }

    @Test("the punctuation written with a character is read with it")
    func thePunctuationIsReadWithTheCharacter() {
        let label = WorksheetAccessibility.label(for: cell("天", pinyin: "tiān", trailing: "，"))

        #expect(label.hasPrefix("天，"))
        #expect(label.contains("tiān"))
    }

    @Test("a character with no reading is read as itself")
    func aCharacterWithNoReadingIsReadAsItself() {
        let plain = WorksheetCell(
            id: 0,
            character: "天",
            pinyin: "",
            syllable: nil,
            isPolyphonic: false,
            context: ""
        )

        #expect(WorksheetAccessibility.label(for: plain) == "天")
    }

    @Test("an empty square is read as an empty square")
    func anEmptySquareIsReadAsAnEmptySquare() {
        #expect(WorksheetAccessibility.label(for: nil) == "Empty square")
    }

    private func cell(_ character: Character, pinyin: String, trailing: String = "") -> WorksheetCell {
        WorksheetCell(
            id: 0,
            character: character,
            pinyin: pinyin,
            syllable: SyllableDecomposer.syllable(from: pinyin),
            isPolyphonic: false,
            context: "",
            trailing: trailing
        )
    }
}
