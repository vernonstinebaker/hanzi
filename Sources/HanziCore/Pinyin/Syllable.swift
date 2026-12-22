import Foundation

/// A Chinese syllable decomposed into its parts.
///
/// A syllable is written as an initial (声母), an optional medial (介音) and a
/// final (韵母), with a tone. Mandarin finals are classified by the medial
/// they open with, which is what the worksheet groups characters by.
public struct Syllable: Hashable, Sendable {
    /// The syllable as written, with its tone mark: "tiān".
    public let spelling: String
    /// The syllable without its tone mark: "tian".
    public let plain: String
    /// The tone, 1 through 4. The neutral tone is 0.
    public let tone: Int
    /// The initial consonant, empty for a zero-initial syllable.
    public let initial: String
    /// The final, in its canonical form: "ian".
    public let final: String
    /// The medial the final opens with: "i", "u", "ü", or empty when the final
    /// has no medial.
    public let medial: String
    /// The group a character is filed under, derived from the medial.
    public var group: SyllableGroup { SyllableGroup(medial: medial) }
}

extension Syllable {
    /// A zero-initial syllable that carries no medial, such as "a" or "ao".
    public var hasMedial: Bool { !medial.isEmpty }
}

/// The group a syllable belongs to.
///
/// Mandarin finals are taught in groups by the medial they open with. A final
/// with no medial ("a", "ao", "an") forms its own single-vowel group.
public enum SyllableGroup: Hashable, Sendable, CaseIterable, Comparable {
    /// Final with no medial: a, o, e, ai, ei, ao, ou, an, en, ang, eng, ong.
    case plain
    /// Final opening with "i": i, ia, ie, iao, iu, ian, in, iang, ing, iong.
    case i
    /// Final opening with "u": u, ua, uo, uai, ui, uan, un, uang, ueng.
    case u
    /// Final opening with "ü": ü, üe, üan, ün.
    case ü

    public init(medial: String) {
        switch medial {
        case "i": self = .i
        case "u": self = .u
        case "ü": self = .ü
        default: self = .plain
        }
    }

    /// The label shown in the worksheet's left margin.
    public var label: String {
        switch self {
        case .plain: "a"
        case .i: "i"
        case .u: "u"
        case .ü: "ü"
        }
    }

    /// The teaching order the worksheet follows: a, o, e then i, u, ü.
    public var order: Int {
        switch self {
        case .plain: 0
        case .i: 1
        case .u: 2
        case .ü: 3
        }
    }

    public static func < (lhs: SyllableGroup, rhs: SyllableGroup) -> Bool {
        lhs.order < rhs.order
    }
}

/// Decomposes a written syllable into its parts.
public enum SyllableDecomposer {
    /// Precomposed vowel plus the tone it carries. The neutral tone is
    /// unmarked, so it never appears here.
    static let toneMarkedVowels: [Character: (base: Character, tone: Int)] = [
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
    /// with a decomposed sequence.
    static let combiningTones: [UnicodeScalar: Int] = [
        "\u{0304}": 1, "\u{0301}": 2, "\u{030C}": 3, "\u{0300}": 4,
    ]

    static let initials = ["zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l",
                           "g", "k", "h", "j", "q", "x", "r", "z", "c", "s"]

    /// Canonical finals.
    static let canonicalFinals: Set<String> = [
        "a", "o", "e", "er", "ai", "ei", "ao", "ou", "an", "en", "ang", "eng", "ong",
        "i", "ia", "ie", "iao", "iou", "ian", "in", "iang", "ing", "iong", "io",
        "u", "ua", "uo", "uai", "uei", "uan", "uen", "uang", "ueng", "uong",
        "ü", "üe", "üan", "ün",
        "ê",
    ]

    /// Finals that stand alone with no initial: the interjections 嗯, 唔, 呣, 哼.
    static let zeroInitialFinals: Set<String> = ["n", "ng", "m", "hm", "hng", "ê"]

    /// Strips tone marks, returning the plain syllable and its tone.
    public static func plainSyllable(_ syllable: String) -> (plain: String, tone: Int) {
        var plain = ""
        var tone = 0
        for character in syllable {
            if let marked = toneMarkedVowels[character] {
                plain.append(marked.base)
                if tone == 0 { tone = marked.tone }
                continue
            }
            let scalars = character.unicodeScalars
            if scalars.count == 2, let base = scalars.first, let mark = scalars.last,
               let markedTone = combiningTones[mark] {
                plain.unicodeScalars.append(base)
                if tone == 0 { tone = markedTone }
                continue
            }
            plain.append(character)
        }
        return (plain, tone)
    }

    /// Splits a plain syllable into its initial and canonical final.
    ///
    /// Handles the orthographic conventions a naive split would miss: y and w
    /// spell a zero initial, u after j q x is really ü, and the clipped finals
    /// iu ui un are the long finals iou uei uen.
    public static func decompose(_ plain: String) -> (initial: String, final: String)? {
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

    /// Builds a syllable from its written form.
    public static func syllable(from spelling: String) -> Syllable? {
        let (plain, tone) = plainSyllable(spelling)
        guard let parts = decompose(plain) else { return nil }
        return Syllable(
            spelling: spelling,
            plain: plain,
            tone: tone,
            initial: parts.initial,
            final: parts.final,
            medial: String(parts.final.prefix(1))
        )
    }
}
