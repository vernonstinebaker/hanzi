import Foundation

/// One page of a document: a piece of text to be written out.
public struct TextPage: Hashable, Sendable, Identifiable {
    public let id: Int
    /// The heading of the page, if it has one.
    public let title: String
    /// The text written on the page.
    public let text: String

    public init(id: Int, title: String, text: String) {
        self.id = id
        self.title = title
        self.text = text
    }
}

/// A text written out as pages, so that each chapter can be a page of its
/// own.
public struct TextDocument: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let pages: [TextPage]

    public init(id: String, title: String, pages: [TextPage]) {
        self.id = id
        self.title = title
        self.pages = pages
    }

    /// Whether a line is the heading of a chapter.
    ///
    /// The heading of a Chinese chapter is written on its own line, as 第N章;
    /// a Western one is written as Chapter N.
    private static let headingPattern = try! NSRegularExpression(
        pattern: "^(第\\s*[0-9０-９一二三四五六七八九十百千零〇两]+\\s*[章節节回卷篇]|Chapter\\s+[0-9IVXLCDMivxlcdm]+)\\s*$"
    )

    /// Splits a text into pages at its chapter headings.
    ///
    /// A text with no headings at all is one page.
    public static func make(id: String, title: String, text: String) -> TextDocument {
        var pages: [TextPage] = []
        var heading = ""
        var body: [String] = []

        func closePage() {
            let content = body.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !content.isEmpty || !heading.isEmpty else { return }
            pages.append(TextPage(id: pages.count, title: heading, text: content))
            heading = ""
            body = []
        }

        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(line)
            if isHeading(line) {
                closePage()
                heading = line.trimmingCharacters(in: .whitespaces)
            } else {
                body.append(line)
            }
        }
        closePage()

        // A text with no headings is a single page, named after the text.
        if pages.count == 1, pages[0].title.isEmpty {
            return TextDocument(id: id, title: title, pages: [
                TextPage(id: 0, title: title, text: pages[0].text)
            ])
        }
        return TextDocument(id: id, title: title, pages: pages)
    }

    /// Whether a line is the heading of a chapter.
    private static func isHeading(_ line: String) -> Bool {
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        return headingPattern.firstMatch(in: line, range: range) != nil
    }
}
