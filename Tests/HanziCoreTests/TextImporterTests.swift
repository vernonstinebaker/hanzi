import CoreGraphics
import Foundation
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import HanziCore

/// The files a reader brings in, and what the app says when it cannot read
/// one of them.
@Suite("The files a reader brings in")
@MainActor
struct TextImporterTests {
    private func session(_ text: String = "") -> WorksheetSession {
        let key = "hanzi.import." + UUID().uuidString
        return WorksheetSession(text: text, store: SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key))
    }

    /// Writes a file to a place of its own, and takes it away afterwards.
    private func write(_ data: Data, as ext: String) throws -> URL {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("hanzi-import-" + UUID().uuidString)
            .appendingPathExtension(ext)
        try data.write(to: url)
        return url
    }

    /// The encoding a Chinese text file is often written in.
    private var gb18030: String.Encoding {
        String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
        ))
    }

    @Test("a text file written in GB18030 is read")
    func aTextFileInGB18030IsRead() async throws {
        let text = "天下田鸟家小桥片"
        let data = try #require(text.data(using: gb18030))
        let url = try write(data, as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session()
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 8)
        #expect(session.status.contains("Read"))
    }

    @Test("a text file written in UTF-16 is read")
    func aTextFileInUTF16IsRead() async throws {
        let text = "天下田鸟家小桥片"
        var data = Data([0xFF, 0xFE])
        data.append(try #require(text.data(using: .utf16LittleEndian)))
        let url = try write(data, as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session()
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 8)
    }

    @Test("a file with no Chinese in it is not opened")
    func aFileWithNoChineseIsNotOpened() async throws {
        let url = try write(Data("Nothing but English here.".utf8), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session("天下")
        await session.open(file: url)

        // The text the reader was reading is still on the page, and the app
        // says why the file was not opened.
        #expect(session.worksheet?.characterCount == 2)
        #expect(session.status.contains("No Chinese"))
    }

    @Test("an empty file is refused")
    func anEmptyFileIsRefused() async throws {
        let url = try write(Data(), as: "txt")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session("天下")
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 2)
        #expect(session.status.contains("empty"))
    }

    @Test("a file that is not text is refused")
    func aFileThatIsNotTextIsRefused() async throws {
        // Bytes that any encoding would read, with a NUL among them: this
        // is what a compiled file looks like.
        var data = Data("AB".utf8)
        data.append(0)
        data.append(contentsOf: Data("CD".utf8))
        let url = try write(data, as: "bin")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session("天下")
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 2)
        #expect(session.status.contains("not a text file"))
    }

    @Test("a PDF that cannot be opened is refused")
    func aCorruptPDFIsRefused() async throws {
        let url = try write(Data("this is not a PDF at all".utf8), as: "pdf")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session("天下")
        await session.open(file: url)

        #expect(session.worksheet?.characterCount == 2)
        #expect(session.status.contains("could not be read"))
    }

    @Test("a picture with no Chinese in it does not replace the text")
    func aPictureWithNoChineseDoesNotReplaceTheText() async throws {
        let renderer = ImageRenderer(content: Text("English only").font(.system(size: 48)).frame(width: 500, height: 120).background(.white))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        let session = session("天下")
        await readingOnePictureAtATime { await session.read(image: image) }

        #expect(session.text == "天下")
        #expect(session.status.contains("No Chinese"))
    }

    #if os(iOS)
    @Test("the open panel does not offer Word documents on the phone")
    func theOpenPanelOffersNoWordDocuments() {
        let identifiers = ImportableFiles.contentTypes.map(\.identifier)

        #expect(!identifiers.contains("org.openxmlformats.wordprocessingml.document"))
        #expect(!identifiers.contains("com.microsoft.word.doc"))
    }

    @Test("a Word document says where it is read")
    func aWordDocumentSaysWhereItIsRead() async throws {
        let url = try write(Data("not really a document".utf8), as: "docx")
        defer { try? FileManager.default.removeItem(at: url) }

        let session = session("天下")
        await session.open(file: url)

        #expect(session.status.contains("Mac"))
    }
    #endif
}
