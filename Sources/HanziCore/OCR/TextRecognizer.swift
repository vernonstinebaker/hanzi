import Foundation
import Vision

extension Character {
    /// Whether the character is a Chinese character.
    public var isChinese: Bool {
        guard unicodeScalars.count == 1, let scalar = unicodeScalars.first else { return false }
        switch scalar.value {
        case 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0x20000...0x2A6DF:
            return true
        default:
            return false
        }
    }

    /// Whether the character is a Chinese punctuation mark.
    ///
    /// The marks that end a clause or a sentence belong to the text: they
    /// are written out with the characters around them.
    public var isChinesePunctuation: Bool {
        "，。、；：？！…—·《》〈〉「」『』（）【】〔〕“”‘’".contains(self)
    }
}

/// Reads Chinese text out of an image.
///
/// Recognition runs entirely on device with the Vision framework, so a photo
/// never leaves the machine.
public struct TextRecognizer: Sendable {
    /// The language the text is read as.
    public enum Language: String, Sendable, CaseIterable {
        case simplified = "zh-Hans"
        case traditional = "zh-Hant"

        public var displayName: String {
            switch self {
            case .simplified: "Simplified Chinese"
            case .traditional: "Traditional Chinese"
            }
        }
    }

    public var language: Language
    /// Whether the recogniser corrects what it reads. Off by default: the
    /// correction pass favours dictionary words over what is actually written.
    public var usesLanguageCorrection: Bool

    public init(language: Language = .simplified, usesLanguageCorrection: Bool = false) {
        self.language = language
        self.usesLanguageCorrection = usesLanguageCorrection
    }

    /// The result of reading an image.
    public struct Result: Sendable {
        /// The recognised text, one line per detected line.
        public let lines: [String]
        /// The recognised text joined into a single string.
        public var text: String { lines.joined(separator: "\n") }
        /// The Chinese characters that were read.
        ///
        /// Vision reads the pinyin written above the characters as well, and
        /// it leaves spaces between the characters of a grid. Only the
        /// Chinese characters belong on a worksheet, in the order they were
        /// read.
        public var characters: String {
            lines.joined().filter { $0.isChinese }
        }
        /// The text as it should be written out: the Chinese and the
        /// punctuation, with the lines of the picture kept as the lines of
        /// the text.
        ///
        /// The pinyin Vision reads above the characters is left out, and so
        /// are the spaces it leaves between the characters of a grid.
        public var writing: String {
            lines
                .map { line in String(line.filter { $0.isChinese || $0.isChinesePunctuation }) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
        }
        /// The confidence Vision reported, 0 through 1.
        public let confidence: Float

        public init(lines: [String], confidence: Float) {
            self.lines = lines
            self.confidence = confidence
        }
    }

    /// The request the recogniser makes of Vision.
    ///
    /// It is made here and nowhere else, so that what the recogniser is told
    /// can be asked of it.
    func makeRequest() -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = [language.rawValue]
        request.usesLanguageCorrection = usesLanguageCorrection
        // Chinese worksheets are laid out on a grid; a small minimum height
        // keeps Vision from trying to read the guide lines as characters.
        request.minimumTextHeight = 0.01
        return request
    }

    /// Reads the Chinese text in an image.
    public func recognize(_ image: CGImage) async throws -> Result {
        let request = makeRequest()

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }
        let confidence = observations.isEmpty
            ? 0
            : observations.compactMap { $0.topCandidates(1).first?.confidence }.reduce(0, +) / Float(observations.count)

        return Result(lines: lines, confidence: confidence)
    }
}
