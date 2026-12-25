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
        case unreadable

        public var errorDescription: String? {
            String(localized: "The file could not be read.")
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
            throw Failure.unreadable
            #endif
        case .text, .image:
            return String(decoding: try Data(contentsOf: url), as: UTF8.self)
        }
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
        for identifier in [
            "org.openxmlformats.wordprocessingml.document",
            "com.microsoft.word.doc"
        ] {
            if let type = UTType(identifier) { types.append(type) }
        }
        return types
    }
}
