#!/usr/bin/env swift
// GeneratePinyinData - builds the embedded pinyin table used by HanziCore.
//
// Sources (both MIT licensed, vendored under Vendor/):
//   Vendor/pinyin-data.txt          https://github.com/mozillazg/pinyin-data
//   Vendor/phrase-pinyin-data.txt   https://github.com/mozillazg/phrase-pinyin-data
//
// Output: Sources/HanziCore/Pinyin/PinyinTableData.swift
//   A zlib-compressed, base64-encoded payload plus the syllable table with the
//   initial / final / group decomposition for every syllable.
//
// Usage: swift Scripts/GeneratePinyinData.swift [--vendor DIR] [--out PATH]

import Foundation
import Compression

// MARK: - Arguments

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
var vendor = root.appendingPathComponent("Vendor")
var output = root.appendingPathComponent("Sources/HanziCore/Pinyin/PinyinTableData.swift")

var arguments = Array(CommandLine.arguments.dropFirst())
while !arguments.isEmpty {
    let flag = arguments.removeFirst()
    switch flag {
    case "--vendor": vendor = URL(fileURLWithPath: arguments.removeFirst())
    case "--out": output = URL(fileURLWithPath: arguments.removeFirst())
    default:
        FileHandle.standardError.write(Data("unknown flag \(flag)\n".utf8))
        exit(2)
    }
}

// MARK: - Tone marks

/// Precomposed vowel plus the tone it carries. The neutral tone is unmarked,
/// so it never appears here.
let toneMarkedVowels: [Character: (base: Character, tone: Int)] = [
    "ā": ("a", 1), "á": ("a", 2), "ǎ": ("a", 3), "à": ("a", 4),
    "ē": ("e", 1), "é": ("e", 2), "ě": ("e", 3), "è": ("e", 4),
    "ī": ("i", 1), "í": ("i", 2), "ǐ": ("i", 3), "ì": ("i", 4),
    "ō": ("o", 1), "ó": ("o", 2), "ǒ": ("o", 3), "ò": ("o", 4),
    "ū": ("u", 1), "ú": ("u", 2), "ǔ": ("u", 3), "ù": ("u", 4),
    "ǖ": ("ü", 1), "ǘ": ("ü", 2), "ǚ": ("ü", 3), "ǜ": ("ü", 4),
    "ń": ("n", 2), "ň": ("n", 3), "ǹ": ("n", 4),
    "ḿ": ("m", 2),
    "ế": ("ê", 2), "ề": ("ê", 4),
]

/// Combining diacritics that carry a tone on a base letter the data spells
/// with a decomposed sequence (for example the interjection 呣 m-grave).
let combiningTones: [UnicodeScalar: Int] = [
    "\u{0304}": 1, "\u{0301}": 2, "\u{030C}": 3, "\u{0300}": 4,
]

/// Strips tone marks, returning the plain syllable and its tone (1...4, or 5
/// for the neutral tone when the syllable carries no mark).
func plainSyllable(_ syllable: String) -> (plain: String, tone: Int) {
    var plain = ""
    var tone = 5
    for character in syllable {
        if let marked = toneMarkedVowels[character] {
            plain.append(marked.base)
            if tone == 5 { tone = marked.tone }
            continue
        }
        let scalars = character.unicodeScalars
        if scalars.count == 2, let base = scalars.first, let mark = scalars.last,
           let markedTone = combiningTones[mark] {
            plain.unicodeScalars.append(base)
            if tone == 5 { tone = markedTone }
            continue
        }
        plain.append(character)
    }
    return (plain, tone)
}

// MARK: - Orthography to phonology

let initials = ["zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l",
                "g", "k", "h", "j", "q", "x", "r", "z", "c", "s"]

/// Canonical finals.
let canonicalFinals: Set<String> = [
    "a", "o", "e", "er", "ai", "ei", "ao", "ou", "an", "en", "ang", "eng", "ong",
    "i", "ia", "ie", "iao", "iou", "ian", "in", "iang", "ing", "iong", "io",
    "u", "ua", "uo", "uai", "uei", "uan", "uen", "uang", "ueng", "uong",
    "ü", "üe", "üan", "ün",
    "ê",
]

/// Finals that stand alone with no initial: the interjections 嗯, 唔, 呣, 哼.
let zeroInitialFinals: Set<String> = ["n", "ng", "m", "hm", "hng", "ê"]

/// Splits a plain syllable into its initial and canonical final.
///
/// Handles the orthographic conventions a naive split would miss: y and w
/// spell a zero initial, u after j q x is really ü, and the clipped finals
/// iu ui un are the long finals iou uei uen.
func decompose(_ plain: String) -> (initial: String, final: String)? {
    var working = plain

    if working.hasPrefix("y") {
        let rest = String(working.dropFirst())
        if rest.hasPrefix("u") {
            working = "ü" + rest.dropFirst()
        } else if rest.hasPrefix("i") {
            working = rest
        } else {
            working = "i" + rest
        }
    } else if working.hasPrefix("w") {
        let rest = String(working.dropFirst())
        working = rest.hasPrefix("u") ? "u" + rest.dropFirst() : "u" + rest
    }

    if let first = working.first, "jqx".contains(first), working.dropFirst().hasPrefix("u") {
        working = String(first) + "ü" + working.dropFirst(2)
    }

    if zeroInitialFinals.contains(working) {
        return ("", working)
    }

    var initial = ""
    var remainder = working
    for candidate in initials where working.hasPrefix(candidate) {
        initial = candidate
        remainder = String(working.dropFirst(candidate.count))
        break
    }

    if remainder.isEmpty {
        remainder = initial
        initial = ""
    }

    switch remainder {
    case "iu": remainder = "iou"
    case "ui": remainder = "uei"
    case "un": remainder = "uen"
    default: break
    }

    guard canonicalFinals.contains(remainder) else { return nil }
    return (initial, remainder)
}

// MARK: - Parsing the vendored data

func parseCharacterData(_ text: String) -> [UInt32: [String]] {
    var result: [UInt32: [String]] = [:]
    for rawLine in text.split(separator: "\n", omittingEmptySubsequences: true) {
        let line = rawLine.trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty, !line.hasPrefix("#") else { continue }
        guard let colon = line.firstIndex(of: ":") else { continue }
        let codePointText = line[line.startIndex..<colon].trimmingCharacters(in: .whitespaces)
        guard codePointText.hasPrefix("U+") else { continue }
        guard let codePoint = UInt32(codePointText.dropFirst(2), radix: 16) else { continue }

        var body = line[line.index(after: colon)...]
        if let hash = body.firstIndex(of: "#") { body = body[body.startIndex..<hash] }
        let readings = body.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !readings.isEmpty else { continue }
        result[codePoint] = readings
    }
    return result
}

func parsePhraseData(_ text: String) -> [String: [String]] {
    var result: [String: [String]] = [:]
    for rawLine in text.split(separator: "\n", omittingEmptySubsequences: true) {
        let line = rawLine.trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty, !line.hasPrefix("#") else { continue }
        guard let colon = line.firstIndex(of: ":") else { continue }
        let phrase = String(line[line.startIndex..<colon]).trimmingCharacters(in: .whitespaces)
        let body = line[line.index(after: colon)...]
            .split(separator: "#", maxSplits: 1, omittingEmptySubsequences: true)[0]
            .trimmingCharacters(in: .whitespaces)
        let readings = body.split(separator: " ").map(String.init).filter { !$0.isEmpty }
        guard !phrase.isEmpty, !readings.isEmpty else { continue }
        result[phrase] = readings
    }
    return result
}

guard let characterText = try? String(contentsOf: vendor.appendingPathComponent("pinyin-data.txt"), encoding: .utf8),
      let phraseText = try? String(contentsOf: vendor.appendingPathComponent("phrase-pinyin-data.txt"), encoding: .utf8) else {
    FileHandle.standardError.write(Data("cannot read vendored pinyin data\n".utf8))
    exit(1)
}

let characters = parseCharacterData(characterText)
let phrases = parsePhraseData(phraseText)

// MARK: - Selecting the phrases that actually disambiguate

/// A phrase earns a place in the table when at least one of its characters is
/// read differently from that character's most common reading. Tone sandhi
/// alone does not qualify: the worksheet shows each character's own reading.
func disambiguates(_ phrase: String, readings: [String], characters: [UInt32: [String]]) -> Bool {
    let charactersInPhrase = Array(phrase)
    guard charactersInPhrase.count == readings.count else { return false }
    for (character, reading) in zip(charactersInPhrase, readings) {
        guard let scalar = character.unicodeScalars.first?.value, let options = characters[scalar] else { continue }
        if plainSyllable(reading).plain != plainSyllable(options[0]).plain { return true }
    }
    return false
}

let usefulPhrases = phrases.filter { disambiguates($0.key, readings: $0.value, characters: characters) }
    .sorted { $0.key < $1.key }

// MARK: - Building the syllable table

var syllableSet = Set<String>()
for readings in characters.values { for reading in readings { syllableSet.insert(reading) } }
for (_, readings) in usefulPhrases { for reading in readings { syllableSet.insert(reading) } }

let syllables = syllableSet.sorted()
var syllableIndex: [String: Int] = [:]
for (index, syllable) in syllables.enumerated() { syllableIndex[syllable] = index }

var syllableRows: [String] = []
var unparsed: [String] = []
for syllable in syllables {
    let plain = plainSyllable(syllable).plain
    guard let parts = decompose(plain) else { unparsed.append(syllable); continue }
    // The group is the opening letter of the final: i, u, ü for a final with a
    // medial, otherwise a, o, e.
    let group = String(parts.final.prefix(1))
    syllableRows.append([syllable, parts.initial, parts.final, group].joined(separator: "|"))
}

// MARK: - Serialising

var lines: [String] = []
lines.append("S\(syllableRows.count)")
lines.append(contentsOf: syllableRows)

let characterEntries = characters
    .filter { (0x4E00...0x9FFF).contains($0.key) }
    .sorted { $0.key < $1.key }
lines.append("C\(characterEntries.count)")
for (codePoint, readings) in characterEntries {
    let indices = readings.compactMap { syllableIndex[$0] }
    guard indices.count == readings.count else { continue }
    lines.append(String(format: "%04X", codePoint) + ":" + indices.map(String.init).joined(separator: ","))
}

lines.append("P\(usefulPhrases.count)")
for (phrase, readings) in usefulPhrases {
    let indices = readings.compactMap { syllableIndex[$0] }
    guard indices.count == readings.count else { continue }
    lines.append(phrase + ":" + indices.map(String.init).joined(separator: ","))
}

let payload = lines.joined(separator: "\n").data(using: .utf8)!

// MARK: - Compressing

func zlibDeflate(_ data: Data) -> Data? {
    let capacity = data.count + 64
    var output = Data(count: capacity)
    let written = output.withUnsafeMutableBytes { destination -> Int in
        data.withUnsafeBytes { source in
            compression_encode_buffer(
                destination.bindMemory(to: UInt8.self).baseAddress!, capacity,
                source.bindMemory(to: UInt8.self).baseAddress!, data.count,
                nil, COMPRESSION_ZLIB)
        }
    }
    guard written > 0 else { return nil }
    output.count = written
    return output
}

guard let compressed = zlibDeflate(payload) else {
    FileHandle.standardError.write(Data("compression failed\n".utf8))
    exit(1)
}
let encoded = compressed.base64EncodedString()

var chunks: [String] = []
var cursor = encoded.startIndex
while cursor < encoded.endIndex {
    let end = encoded.index(cursor, offsetBy: 4096, limitedBy: encoded.endIndex) ?? encoded.endIndex
    chunks.append(String(encoded[cursor..<end]))
    cursor = end
}

// MARK: - Emitting the Swift source

var swift = """
// Generated by Scripts/GeneratePinyinData.swift - do not edit.
//
// Character and phrase pinyin data from mozillazg/pinyin-data and
// mozillazg/phrase-pinyin-data (both MIT licensed), vendored under Vendor/.
//
// The table is stored zlib-compressed and base64-encoded so it costs a single
// string literal in the binary instead of several hundred kilobytes of text.

enum PinyinTableData {
    /// Compressed payload chunks, concatenated at load time.
    static let payloadChunks: [String] = [
"""

swift += "\n"
for chunk in chunks { swift += "        \"\(chunk)\",\n" }

swift += """
    ]

    /// Counts baked in for a cheap sanity check at load time.
    static let syllableCount = \(syllableRows.count)
    static let characterCount = \(characterEntries.count)
    static let phraseCount = \(usefulPhrases.count)
}

"""
try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
try swift.write(to: output, atomically: true, encoding: .utf8)

print("wrote \(output.path)")
print("  syllables: \(syllableRows.count) (unparsed: \(unparsed.count))")
print("  characters: \(characterEntries.count)")
print("  phrases: \(usefulPhrases.count)")
print("  raw: \(payload.count) bytes -> compressed \(compressed.count) bytes -> base64 \(encoded.count)")
if !unparsed.isEmpty {
    print("  unparsed syllables: \(unparsed.prefix(20).joined(separator: ", "))")
}
