import Foundation

/// One character cell in the worksheet.
public struct WorksheetCell: Identifiable, Hashable, Sendable {
    public let id: Int
    /// The character shown in the cell.
    public let character: Character
    /// The pinyin written above the cell.
    public let pinyin: String
    /// The syllable the pinyin came from.
    public let syllable: Syllable?
    /// Whether the character can read differently in another context.
    public let isPolyphonic: Bool
    /// The text around the character.
    public let context: String
}

/// A run of cells, one worksheet row.
public struct WorksheetRow: Identifiable, Hashable, Sendable {
    public let id: Int
    public let cells: [WorksheetCell]
}

/// A group of characters sharing a medial.
public struct WorksheetGroup: Identifiable, Hashable, Sendable {
    public let id: Int
    /// The group: its label is the medial the finals open with.
    public let group: SyllableGroup
    /// The rows of cells.
    public let rows: [WorksheetRow]

    public init(id: Int, group: SyllableGroup, rows: [WorksheetRow]) {
        self.id = id
        self.group = group
        self.rows = rows
    }
}

/// A finished worksheet, ready to render.
public struct Worksheet: Hashable, Sendable {
    public let groups: [WorksheetGroup]
    public let characters: [AnnotatedCharacter]
    /// The text the worksheet was built from.
    public let source: String

    public var isEmpty: Bool { characters.isEmpty }
    /// The total number of characters on the worksheet.
    public var characterCount: Int { characters.count }
}

/// Builds worksheets from Chinese text.
public struct WorksheetBuilder: Sendable {
    private let resolver: PinyinResolver
    /// How many characters fit on a row.
    public let charactersPerRow: Int

    public init(resolver: PinyinResolver = PinyinResolver(), charactersPerRow: Int = 8) {
        self.resolver = resolver
        self.charactersPerRow = max(1, charactersPerRow)
    }

    /// Builds a worksheet grouped by the medial of each character's final.
    ///
    /// Characters keep the order they appear in the source text within their
    /// group, so a worksheet reads in the order the text was written.
    public func build(from text: String) -> Worksheet {
        let annotated = resolver.annotate(text)
        let chinese = annotated.filter { $0.syllable != nil }

        var buckets: [SyllableGroup: [AnnotatedCharacter]] = [:]
        for character in chinese {
            guard let syllable = character.syllable else { continue }
            buckets[syllable.group, default: []].append(character)
        }

        // Every row on the worksheet is numbered once, so a list of rows drawn
        // from different groups never repeats an identity.
        var nextRowID = 0
        let groups = buckets
            .sorted { $0.key < $1.key }
            .enumerated()
            .map { groupIndex, entry -> WorksheetGroup in
                let (group, characters) = entry
                let rows = chunk(characters, by: charactersPerRow).map { row in
                    let id = nextRowID
                    nextRowID += 1
                    return WorksheetRow(id: id, cells: row.map { character in
                        WorksheetCell(
                            id: character.id,
                            character: character.character,
                            pinyin: character.syllable?.spelling ?? "",
                            syllable: character.syllable,
                            isPolyphonic: character.isPolyphonic,
                            context: character.context
                        )
                    })
                }
                return WorksheetGroup(id: groupIndex, group: group, rows: rows)
            }

        return Worksheet(groups: groups, characters: chinese, source: text)
    }

    /// Builds a worksheet that keeps the source order, without grouping.
    public func buildUngrouped(from text: String) -> Worksheet {
        let annotated = resolver.annotate(text)
        let chinese = annotated.filter { $0.syllable != nil }
        let rows = chunk(chinese, by: charactersPerRow).enumerated().map { rowIndex, row in
            WorksheetRow(id: rowIndex, cells: row.enumerated().map { _, character in
                WorksheetCell(
                    id: character.id,
                    character: character.character,
                    pinyin: character.syllable?.spelling ?? "",
                    syllable: character.syllable,
                    isPolyphonic: character.isPolyphonic,
                    context: character.context
                )
            })
        }
        // The worksheet keeps the source order, so it is not filed under any
        // medial.
        let group = WorksheetGroup(id: 0, group: .plain, rows: rows)
        return Worksheet(groups: [group], characters: chinese, source: text)
    }

    /// The same builder, with a different number of characters on a row.
    ///
    /// The paper decides how many characters fit across it, so the rows of
    /// the worksheet are cut to the width of the page.
    public func withCharactersPerRow(_ count: Int) -> WorksheetBuilder {
        WorksheetBuilder(resolver: resolver, charactersPerRow: count)
    }

    private func chunk(_ characters: [AnnotatedCharacter], by size: Int) -> [[AnnotatedCharacter]] {
        stride(from: 0, to: characters.count, by: size).map {
            Array(characters[$0..<min($0 + size, characters.count)])
        }
    }
}
