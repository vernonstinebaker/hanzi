import CoreGraphics
import SwiftUI
import Testing
@testable import HanziCore

@Suite("The worksheet session")
@MainActor
struct WorksheetSessionTests {
    @Test("lays the text out as a worksheet")
    func laysTheTextOut() {
        let session = WorksheetSession(text: "天下坐全")

        #expect(session.worksheet?.groups.map(\.group) == [.i, .u, .ü])
        #expect(session.worksheet?.characterCount == 4)
    }

    @Test("reads a picture into the worksheet")
    func readsAPicture() async throws {
        let session = WorksheetSession(text: "")
        let renderer = ImageRenderer(
            content: Text("天下田鸟")
                .font(.system(size: 64))
                .foregroundStyle(.black)
                .frame(width: 700, height: 130)
                .background(.white)
        )
        renderer.scale = 2
        let image = try #require(renderer.cgImage)

        await session.read(image: image)

        #expect(session.worksheet?.characterCount == 4)
        #expect(session.text == "天下田鸟")
    }

    @Test("writes the worksheet as a PDF")
    func writesAPDF() throws {
        let session = WorksheetSession(text: "天下田鸟")

        let data = try #require(session.pdfData())

        #expect(String(decoding: data.prefix(5), as: UTF8.self) == "%PDF-")
    }
}
