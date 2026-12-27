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
    /// The punctuation written after the character.
    ///
    /// A comma or a full stop belongs to the character before it. It is
    /// written with that character rather than in a cell of its own, so it
    /// never stands alone at the start of a row, and it does not reserve the
    /// room a character needs for its pinyin.
    public var trailing: String = ""
}

/// A line of the text, as it is read: the characters with the punctuation
/// that follows each of them.
public struct WorksheetLine: Identifiable, Hashable, Sendable {
    public let id: Int
    public let cells: [WorksheetCell]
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
    /// The text as it is read: one line for each line of the text, with the
    /// punctuation written after the character it follows.
    public let lines: [WorksheetLine]
    public let characters: [AnnotatedCharacter]
    /// The text the worksheet was built from.
    public let source: String

    public var isEmpty: Bool { characters.isEmpty }
    /// The total number of characters on the worksheet.
    public var characterCount: Int { characters.count }

    /// The text of the worksheet as it was written: the characters with
    /// the punctuation that follows them, one line of the text to a line.
    ///
    /// It is what a reader gets when they copy the text of a page, so it is
    /// the text and not the shape of the sheet: a paragraph that is wrapped
    /// across the rows of the reading column is still one line when it is
    /// copied. The lines of a worksheet are the rows the reading column was
    /// wrapped into, so a line break is a line break of the text only where
    /// the text itself has one, which is where the characters on either side
    /// of it are not neighbours in the text they were written in.
    public var plainText: String {
        let written = Array(source)
        var text = ""
        var previous: Int?
        for line in lines {
            for cell in line.cells {
                if let previous, cell.id > previous + 1, cell.id <= written.count {
                    let between = written[(previous + 1)..<cell.id]
                    if between.contains(where: \.isNewline) { text += "\n" }
                }
                text += String(cell.character) + cell.trailing
                previous = cell.id
            }
        }
        return text
    }
}

/// A page of the text, with the worksheet written on it.
public struct WorksheetPage: Identifiable, Hashable, Sendable {
    /// The number of the page in the text.
    public let id: Int
    /// The name of the page.
    public let title: String
    /// The worksheet on the page.
    public let worksheet: Worksheet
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

        return Worksheet(
            groups: groups,
            lines: lines(of: annotated).enumerated().map { WorksheetLine(id: $0.offset, cells: $0.element) },
            characters: chinese,
            source: text
        )
    }

    /// Reads every character of the text, with the reading chosen for it.
    ///
    /// Reading the text is the slow part of laying it out, so a reader that
    /// lays the same text out again keeps what it has read.
    public func annotate(_ text: String) -> [AnnotatedCharacter] {
        resolver.annotate(text)
    }

    /// Builds a worksheet that keeps the source order, with the punctuation.
    public func buildUngrouped(from text: String) -> Worksheet {
        worksheet(from: annotate(text), source: text)
    }

    /// Builds a worksheet from characters that have already been read.
    ///
    /// The rows are cut to the width of the paper, and a line of the text
    /// starts a new row, so the shape of the text is kept. No cell is left
    /// empty: a row is only as long as the text in it.
    public func worksheet(
        from annotated: [AnnotatedCharacter],
        charactersPerRow: Int? = nil,
        source: String = ""
    ) -> Worksheet {
        let chinese = annotated.filter { $0.syllable != nil }
        let lines = lines(of: annotated)
        let rows = rows(of: annotated, charactersPerRow: charactersPerRow)

        // The worksheet keeps the source order, so it is not filed under any
        // medial.
        let group = WorksheetGroup(id: 0, group: .plain, rows: rows.enumerated().map { rowIndex, row in
            WorksheetRow(id: rowIndex, cells: row.cells)
        })
        return Worksheet(
            groups: [group],
            lines: lines.enumerated().map { WorksheetLine(id: $0.offset, cells: $0.element) },
            characters: chinese,
            source: source
        )
    }

    /// One row of the worksheet, and whether it is the first row of a line
    /// of the text.
    struct Row: Sendable {
        var cells: [WorksheetCell]
        var startsLine: Bool
    }

    /// The rows of the worksheet, cut from the lines of the text to the
    /// width of the paper.
    ///
    /// A punctuation mark takes half the room of a character, so a row with
    /// commas holds fewer squares. A line of the text starts a new row.
    func rows(of annotated: [AnnotatedCharacter], charactersPerRow: Int? = nil) -> [Row] {
        let perRow = charactersPerRow ?? self.charactersPerRow
        var rows: [Row] = []

        for line in lines(of: annotated) {
            var cells: [WorksheetCell] = []
            var used = 0.0
            var startsLine = true
            for cell in line {
                cells.append(cell)
                used += 1 + Double(cell.trailing.count) * 0.5
                if used >= Double(perRow) {
                    rows.append(Row(cells: cells, startsLine: startsLine))
                    cells = []
                    used = 0
                    startsLine = false
                }
            }
            if !cells.isEmpty { rows.append(Row(cells: cells, startsLine: startsLine)) }
        }
        return rows
    }

    /// The lines of the text, with the punctuation written after the
    /// character it follows.
    ///
    /// The Chinese and the punctuation are written out. The pinyin Vision
    /// reads above the characters, and the spaces it leaves between the
    /// cells, are not.
    func lines(of annotated: [AnnotatedCharacter]) -> [[WorksheetCell]] {
        var lines: [[WorksheetCell]] = []
        var line: [WorksheetCell] = []

        for item in annotated {
            // A line of the text ends the line of the worksheet.
            if item.character.isNewline {
                if !line.isEmpty {
                    lines.append(line)
                    line = []
                }
                continue
            }
            if item.syllable != nil {
                line.append(WorksheetCell(
                    id: item.id,
                    character: item.character,
                    pinyin: item.syllable?.spelling ?? "",
                    syllable: item.syllable,
                    isPolyphonic: item.isPolyphonic,
                    context: item.context
                ))
            } else if item.character.isChinesePunctuation {
                // A comma belongs to the character before it, even when a
                // line break falls between them.
                if !line.isEmpty {
                    line[line.count - 1].trailing += String(item.character)
                } else if let last = lines.indices.last, !lines[last].isEmpty {
                    lines[last][lines[last].count - 1].trailing += String(item.character)
                }
            }
        }
        if !line.isEmpty { lines.append(line) }
        return lines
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
