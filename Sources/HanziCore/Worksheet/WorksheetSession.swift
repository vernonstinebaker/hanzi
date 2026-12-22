import CoreGraphics
import Foundation
import HanziCore
import ImageIO
import Observation

/// What the app shows, and what it can do with what the user gives it.
///
/// The model lives in the library so that the Mac app and the phone app
/// behave the same way.
@Observable
@MainActor
public final class WorksheetSession {
    /// The Chinese the user typed, pasted, or read from a picture.
    public var text: String = ""
    /// The worksheet on screen.
    public private(set) var worksheet: Worksheet?
    /// What happened last, shown under the input.
    public var status: String = ""
    /// Whether a picture is being read.
    public private(set) var isReading = false

    private let builder: WorksheetBuilder
    private let reader: WorksheetReader

    public init(
        text: String = "天下田鸟家小桥片",
        builder: WorksheetBuilder = WorksheetBuilder(),
        reader: WorksheetReader = WorksheetReader()
    ) {
        self.text = text
        self.builder = builder
        self.reader = reader
        rebuild()
    }

    /// Lays the text out as a worksheet.
    public func rebuild() {
        worksheet = builder.build(from: text)
        if worksheet?.isEmpty == true { status = "" }
    }

    /// Reads the Chinese out of a picture and lays it out as a worksheet.
    public func read(image: CGImage) async {
        isReading = true
        defer { isReading = false }
        do {
            let sheet = try await reader.worksheet(from: image)
            worksheet = sheet
            text = sheet.characters.map { String($0.character) }.joined()

            status = sheet.isEmpty
                ? "No Chinese characters were found in that picture."
                : "Read \(sheet.characterCount) characters from the picture."
        } catch {
            status = "That picture could not be read: \(error.localizedDescription)"
        }
    }

    /// Reads the Chinese out of an image file.
    public func read(file: URL) async {
        do {
            let data = try Data(contentsOf: file)
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                status = "That file is not a picture."
                return
            }
            await read(image: image)
        } catch {
            status = "That file could not be opened: \(error.localizedDescription)"
        }
    }

    /// The worksheet as a PDF.
    public func pdfData() -> Data? {
        guard let worksheet else { return nil }
        return try? WorksheetPDF.data(for: worksheet)
    }

    /// Writes the worksheet as a PDF.
    public func writePDF(to url: URL) {
        do {
            guard let data = pdfData() else { return }
            try data.write(to: url)
            status = "Wrote \(url.lastPathComponent)."
        } catch {
            status = "The PDF could not be written: \(error.localizedDescription)"
        }
    }
}
