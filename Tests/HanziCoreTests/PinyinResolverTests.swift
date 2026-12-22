import Foundation
import Testing
@testable import HanziCore

@Suite("PinyinResolver")
struct PinyinResolverTests {
    private let resolver = PinyinResolver()

    @Test("reads a character that has one reading")
    func singleReading() {
        let annotated = resolver.annotate("天")
        #expect(annotated.count == 1)
        #expect(annotated[0].character == "天")
        #expect(annotated[0].syllable?.spelling == "tiān")
    }

    @Test("reads a polyphonic character from the phrase around it")
    func polyphonicFromPhrase() {
        // 行 reads háng in 银行 and xíng on its own.
        let bank = resolver.annotate("银行")
        #expect(bank.count == 2)
        #expect(bank[0].syllable?.spelling == "yín")
        #expect(bank[1].syllable?.spelling == "háng")
        #expect(bank[1].isPolyphonic)
    }

    @Test("reads a polyphonic character from a different phrase")
    func polyphonicFromOtherPhrase() {
        // 行 reads xíng in 行走, not the háng of 银行.
        let walking = resolver.annotate("行走")
        #expect(walking.count == 2)
        #expect(walking[0].character == "行")
        #expect(walking[0].syllable?.spelling == "xíng")
        #expect(walking[1].character == "走")
        #expect(walking[1].syllable?.spelling == "zǒu")
    }

    @Test("falls back to the common reading outside a known phrase")
    func fallsBackToCommonReading() {
        let alone = resolver.annotate("行")
        #expect(alone[0].syllable?.spelling == "xíng")
    }

    @Test("prefers the longest phrase that matches")
    func longestPhraseWins() {
        // 重 reads zhòng in 重要 but chóng in 重复.
        let important = resolver.annotate("重要")
        #expect(important[0].syllable?.spelling == "zhòng")

        let again = resolver.annotate("重复")
        #expect(again[0].syllable?.spelling == "chóng")
    }

    @Test("prefers a longer phrase over the shorter one it starts with")
    func longerPhraseBeatsItsPrefix() {
        // 摸不着边 and 摸不着 are both in the dictionary and they disagree
        // about 着. The longer phrase wins, so 着 reads zhuó and not zháo.
        let edge = resolver.annotate("摸不着边")
        #expect(edge.count == 4)
        #expect(edge[2].character == "着")
        #expect(edge[2].syllable?.spelling == "zhuó")

        // On its own, the shorter phrase applies.
        let touch = resolver.annotate("摸不着")
        #expect(touch[2].syllable?.spelling == "zháo")
    }

    @Test("holds both halves of the overlapping phrase pair")
    func overlappingPhrasesAreBothInTheTable() {
        // Guards the test above: if the dictionary ever drops one of the two
        // phrases, the longest-match behaviour is no longer being exercised.
        let table = PinyinTable.shared
        #expect(table.readings(forPhrase: "摸不着")?.count == 3)
        #expect(table.readings(forPhrase: "摸不着边")?.count == 4)
    }

    @Test("keeps every character of the source text")
    func keepsEveryCharacter() {
        let annotated = resolver.annotate("天下田鸟")
        #expect(annotated.count == 4)
        #expect(annotated.map(\.character) == ["天", "下", "田", "鸟"])
        // Identifiers are the positions in the text.
        #expect(annotated.map(\.id) == [0, 1, 2, 3])
    }

    @Test("leaves a character with no reading empty")
    func unknownCharacter() {
        let annotated = resolver.annotate("A天")
        #expect(annotated.count == 2)
        #expect(annotated[0].syllable == nil)
        #expect(annotated[0].alternatives.isEmpty)
        #expect(annotated[1].syllable?.spelling == "tiān")
    }

    @Test("carries the surrounding text for each character")
    func carriesContext() {
        let annotated = resolver.annotate("银行")
        #expect(annotated[1].context.contains("银"))
    }

    @Test("annotates an empty string as nothing")
    func emptyInput() {
        #expect(resolver.annotate("").isEmpty)
    }
}
