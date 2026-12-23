import CoreGraphics
import Foundation

/// Turns a picture of Chinese into a worksheet.
public struct WorksheetReader: Sendable {
    private let recognizer: TextRecognizer
    private let builder: WorksheetBuilder

    public init(
        recognizer: TextRecognizer = TextRecognizer(),
        builder: WorksheetBuilder = WorksheetBuilder()
    ) {
        self.recognizer = recognizer
        self.builder = builder
    }

    /// What was read out of a picture.
    public struct Read: Sendable {
        /// The text as it was written in the picture: the Chinese, the
        /// punctuation, and the lines of the picture.
        public let text: String
        /// The worksheet laid out from the text.
        public let worksheet: Worksheet
    }

    /// Reads the Chinese out of a picture.
    ///
    /// The text is kept as it was written: the punctuation stays, and so do
    /// the lines of the picture. The pinyin Vision reads above the
    /// characters, and the spaces it leaves between the characters of a
    /// grid, are left out.
    public func read(from image: CGImage) async throws -> Read {
        let result = try await recognizer.recognize(image)
        let text = result.writing
        return Read(text: text, worksheet: builder.buildUngrouped(from: text))
    }

    /// The worksheet read out of a picture.
    public func worksheet(from image: CGImage) async throws -> Worksheet {
        try await read(from: image).worksheet
    }
}
