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

    /// Reads the Chinese out of a picture and lays it out as a worksheet.
    ///
    /// Only the Chinese characters are used: the pinyin that Vision reads
    /// above them, and the spaces it leaves between the characters of a grid,
    /// are dropped.
    public func worksheet(from image: CGImage) async throws -> Worksheet {
        let result = try await recognizer.recognize(image)
        return builder.build(from: result.characters)
    }
}
