import Foundation

/// A character paired with the pinyin reading chosen for it.
public struct AnnotatedCharacter: Identifiable, Hashable, Sendable {
    /// A stable identity for SwiftUI lists.
    public let id: Int
    /// The character itself.
    public let character: Character
    /// The reading chosen for this character.
    public let syllable: Syllable?
    /// Every reading the character has, most common first. More than one entry
    /// means the character is polyphonic.
    public let alternatives: [Syllable]
    /// The text this character came from, used to pick a contextual reading.
    public let context: String

    public init(id: Int, character: Character, syllable: Syllable?, alternatives: [Syllable], context: String) {
        self.id = id
        self.character = character
        self.syllable = syllable
        self.alternatives = alternatives
        self.context = context
    }

    /// Whether the character reads differently depending on context.
    public var isPolyphonic: Bool { alternatives.count > 1 }
}

/// Turns Chinese text into characters with their pinyin.
///
/// Polyphonic characters are resolved with the phrase dictionary: the longest
/// phrase in the surrounding text wins, so 银行 reads 银 yín and 行 háng, not
/// 行 xíng.
public struct PinyinResolver: Sendable {
    private let table: PinyinTable
    /// The longest phrase the dictionary is searched for.
    private let maximumPhraseLength: Int

    public init(table: PinyinTable = .shared, maximumPhraseLength: Int = 6) {
        self.table = table
        self.maximumPhraseLength = maximumPhraseLength
    }

    /// Resolves every character in the text.
    public func annotate(_ text: String) -> [AnnotatedCharacter] {
        let characters = Array(text)
        guard !characters.isEmpty else { return [] }

        // The reading chosen for each position, filled in as phrases match.
        var readings = Array(repeating: Syllable?.none, count: characters.count)
        var index = 0
        while index < characters.count {
            if let (length, phraseReadings) = matchPhrase(in: characters, at: index) {
                for offset in 0..<length {
                    readings[index + offset] = phraseReadings[offset]
                }
                index += length
            } else {
                readings[index] = table.primaryReading(for: characters[index])
                index += 1
            }
        }

        return characters.enumerated().map { position, character in
            AnnotatedCharacter(
                id: position,
                character: character,
                syllable: readings[position],
                alternatives: table.readings(forCharacter: character),
                context: Self.context(around: characters, at: position)
            )
        }
    }

    /// Finds the longest dictionary phrase starting at the given position.
    private func matchPhrase(in characters: [Character], at index: Int) -> (Int, [Syllable])? {
        let upperBound = min(maximumPhraseLength, characters.count - index)
        guard upperBound >= 2 else { return nil }
        for length in stride(from: upperBound, through: 2, by: -1) {
            let candidate = String(characters[index..<(index + length)])
            guard let readings = table.readings(forPhrase: candidate), readings.count == length else { continue }
            return (length, readings)
        }
        return nil
    }

    /// The reading chosen for one character, without resolving the whole text.
    public func reading(for character: Character) -> Syllable? {
        table.primaryReading(for: character)
    }

    /// A short window of surrounding text, used for display and for reasoning
    /// about a reading.
    static func context(around characters: [Character], at position: Int) -> String {
        let lower = max(0, position - 4)
        let upper = min(characters.count, position + 5)
        return String(characters[lower..<upper])
    }
}
