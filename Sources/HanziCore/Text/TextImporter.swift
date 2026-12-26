import Foundation
import PDFKit
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Reads the text of a file the reader brings in.
///
/// A text file is taken as it is. A PDF is taken from the text it carries,
/// and a scan of a PDF is read as the pictures of its pages. A Word document
/// is read with the system's own reader.
public enum TextImporter {
    /// What kind of file a URL is, by its extension.
    public enum Kind: Sendable, Equatable {
        /// A text written out as it is.
        case text
        /// A PDF, which may carry text or be a scan.
        case pdf
        /// A Word document.
        case word
        /// A picture to read.
        case image
    }

    /// A file that could not be read.
    public enum Failure: Error, LocalizedError {
        /// The file could not be opened at all.
        case unreadable
        /// The file holds nothing.
        case empty
        /// The file is not a text Hanzi can read.
        case notText
        /// The file is a Word document, which is read on the Mac.
        case wordIsReadOnTheMac

        public var errorDescription: String? {
            switch self {
            case .unreadable: String(localized: "The file could not be read.")
            case .empty: String(localized: "The file is empty.")
            case .notText: String(localized: "The file is not a text file.")
            case .wordIsReadOnTheMac: String(localized: "Word documents are read on the Mac.")
            }
        }
    }

    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "heic", "tif", "tiff", "gif", "bmp", "webp"
    ]
    private static let wordExtensions: Set<String> = ["doc", "docx"]

    /// The kind of file a URL is.
    public static func kind(of url: URL) -> Kind {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" { return .pdf }
        if wordExtensions.contains(ext) { return .word }
        if imageExtensions.contains(ext) { return .image }
        return .text
    }

    /// The text a file carries.
    ///
    /// A PDF that is a scan carries no text: the string it gives back is
    /// empty, and the pages are read as pictures instead.
    public static func text(of url: URL) throws -> String {
        switch kind(of: url) {
        case .pdf:
            guard let document = PDFDocument(url: url) else { throw Failure.unreadable }
            return (0..<document.pageCount)
                .compactMap { document.page(at: $0)?.string }
                .joined(separator: "\n")
        case .word:
            #if os(macOS)
            let type: NSAttributedString.DocumentType =
                url.pathExtension.lowercased() == "docx" ? .officeOpenXML : .docFormat
            return try NSAttributedString(
                url: url,
                options: [.documentType: type],
                documentAttributes: nil
            ).string
            #else
            throw Failure.wordIsReadOnTheMac
            #endif
        case .text:
            return try decode(try Data(contentsOf: url))
        case .image:
            // A picture is read with Vision, not as text.
            throw Failure.notText
        }
    }

    /// The text a file carries, whatever it was written in.
    ///
    /// A text file is most often UTF-8, sometimes UTF-16 with a mark at its
    /// head, and a Chinese one is often GB18030. Each is tried in turn, and
    /// a file that none of them can read is not a text file.
    private static func decode(_ data: Data) throws -> String {
        guard !data.isEmpty else { throw Failure.empty }
        // A file with a NUL in it is not text, whatever it is called.
        guard !data.contains(0) else { throw Failure.notText }

        if let text = String(data: data, encoding: .utf8) { return text }

        if data.count >= 2 {
            let head = (data[data.startIndex], data[data.startIndex + 1])
            if head == (0xFF, 0xFE), let text = String(data: data, encoding: .utf16LittleEndian) {
                return text
            }
            if head == (0xFE, 0xFF), let text = String(data: data, encoding: .utf16BigEndian) {
                return text
            }
        }

        let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
        ))
        if let text = String(data: data, encoding: gb18030) { return text }

        throw Failure.notText
    }

    /// The pages of a PDF as pictures, for a scan that carries no text.
    public static func pageImages(of url: URL) throws -> [CGImage] {
        guard let document = PDFDocument(url: url) else { throw Failure.unreadable }
        return (0..<document.pageCount).compactMap { index -> CGImage? in
            guard let page = document.page(at: index) else { return nil }
            let bounds = page.bounds(for: .mediaBox)
            // Twice the size of the page: enough for Vision to read small
            // characters, without making a page of a long document enormous.
            let size = CGSize(width: bounds.width * 2, height: bounds.height * 2)
            let image = page.thumbnail(of: size, for: .mediaBox)
            #if os(macOS)
            return image.cgImage(forProposedRect: nil, context: nil, hints: nil)
            #else
            return image.cgImage
            #endif
        }
    }
}

/// The kinds of file the reader can bring in.
public enum ImportableFiles {
    /// The content types the open panel offers.
    public static var contentTypes: [UTType] {
        var types: [UTType] = [.image, .plainText, .pdf]
        #if os(macOS)
        // Word documents are read with AppKit's own reader, which the phone
        // does not have: the phone is not offered what it cannot open.
        for identifier in [
            "org.openxmlformats.wordprocessingml.document",
            "com.microsoft.word.doc"
        ] {
            if let type = UTType(identifier) { types.append(type) }
        }
        #endif
        return types
    }
}
