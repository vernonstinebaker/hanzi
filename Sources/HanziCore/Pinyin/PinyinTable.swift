import Compression
import Foundation

/// The pinyin dictionary.
///
/// Character readings come from the vendored pinyin data; phrase readings
/// supply the correct reading for a polyphonic character in context.
public final class PinyinTable: @unchecked Sendable {
    /// Every syllable in the table, indexed by position.
    public let syllables: [Syllable]

    private let characterReadings: [Character: [Int]]
    private let phraseReadings: [String: [Int]]

    /// The shared table. Loading decompresses and parses roughly 330 KB of
    /// data, which happens once.
    public static let shared = PinyinTable()

    init() {
        let payload = PinyinTableData.payloadChunks.joined()
        guard let data = Data(base64Encoded: payload),
              let decompressed = Self.inflate(data) else {
            preconditionFailure("Hanzi: the embedded pinyin table is corrupt")
        }

        var syllableList: [Syllable] = []
        var characters: [Character: [Int]] = [:]
        var phrases: [String: [Int]] = [:]

        var lines = String(decoding: decompressed, as: UTF8.self)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
        var cursor = 0

        func nextCount() -> Int {
            guard cursor < lines.count else { return 0 }
            // Section headers read "S1493", "C20924", "P3473".
            let count = Int(lines[cursor].dropFirst()) ?? 0
            cursor += 1
            return count
        }

        let syllableCount = nextCount()
        for _ in 0..<syllableCount where cursor < lines.count {
            let parts = lines[cursor].split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            cursor += 1
            guard parts.count == 4, let syllable = SyllableDecomposer.syllable(from: parts[0]) else { continue }
            // The generator computes the decomposition; trust it over a second
            // pass so the table and the engine can never disagree.
            syllableList.append(Syllable(
                spelling: syllable.spelling,
                plain: syllable.plain,
                tone: syllable.tone,
                initial: parts[1],
                final: parts[2],
                medial: parts[3]
            ))
        }

        let characterCount = nextCount()
        for _ in 0..<characterCount where cursor < lines.count {
            let line = lines[cursor]
            cursor += 1
            guard let separator = line.firstIndex(of: ":") else { continue }
            let codePointText = String(line[line.startIndex..<separator])
            guard let codePoint = UInt32(codePointText, radix: 16),
                  let scalar = Unicode.Scalar(codePoint) else { continue }
            let indices = line[line.index(after: separator)...].split(separator: ",").compactMap { Int($0) }
            guard !indices.isEmpty else { continue }
            characters[Character(scalar)] = indices
        }

        let phraseCount = nextCount()
        for _ in 0..<phraseCount where cursor < lines.count {
            let line = lines[cursor]
            cursor += 1
            guard let separator = line.firstIndex(of: ":") else { continue }
            let phrase = String(line[line.startIndex..<separator])
            let indices = line[line.index(after: separator)...].split(separator: ",").compactMap { Int($0) }
            guard !phrase.isEmpty, !indices.isEmpty else { continue }
            phrases[phrase] = indices
        }

        self.syllables = syllableList
        self.characterReadings = characters
        self.phraseReadings = phrases
    }

    /// The readings of a character, most common first.
    public func readings(forCharacter character: Character) -> [Syllable] {
        guard let indices = characterReadings[character] else { return [] }
        return indices.compactMap { index in
            syllables.indices.contains(index) ? syllables[index] : nil
        }
    }

    /// The most common reading of a character.
    public func primaryReading(for character: Character) -> Syllable? {
        readings(forCharacter: character).first
    }

    /// The readings a phrase assigns to its characters.
    public func readings(forPhrase phrase: String) -> [Syllable]? {
        guard let indices = phraseReadings[phrase] else { return nil }
        return indices.compactMap { index in
            syllables.indices.contains(index) ? syllables[index] : nil
        }
    }

    /// Inflates a zlib stream.
    static func inflate(_ data: Data) -> Data? {
        guard !data.isEmpty else { return nil }
        var output = Data(count: data.count * 4)
        let capacity = output.count
        let written = output.withUnsafeMutableBytes { destination -> Int in
            data.withUnsafeBytes { source in
                compression_decode_buffer(
                    destination.bindMemory(to: UInt8.self).baseAddress!, capacity,
                    source.bindMemory(to: UInt8.self).baseAddress!, data.count,
                    nil, COMPRESSION_ZLIB
                )
            }
        }
        guard written > 0 else { return nil }
        output.count = written
        return output
    }
}
