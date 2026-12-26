import CoreGraphics
import SwiftUI
import Testing
@testable import HanziCore

@Suite("Worksheet PDF")
struct WorksheetPDFTests {
    private let sheet = WorksheetBuilder().build(from: "天下田鸟家小桥片")

    @Test("writes a PDF of the worksheet")
    func writesAPDF() throws {
        let data = try WorksheetPDF.data(for: sheet)

        #expect(data.count > 0)
        #expect(String(decoding: data.prefix(5), as: UTF8.self) == "%PDF-")
    }

    @Test("the page is A4")
    func thePageIsA4() throws {
        let document = try document(for: sheet)
        let box = document.page(at: 1)?.getBoxRect(.mediaBox)

        #expect(document.numberOfPages == 1)
        #expect(abs((box?.width ?? 0) - 595.28) < 1)
        #expect(abs((box?.height ?? 0) - 841.89) < 1)
    }

    @Test("a long worksheet runs over several pages")
    func aLongWorksheetRunsOverSeveralPages() throws {
        let text = String(repeating: "天下田鸟家小桥片两见江莲尖夏边校", count: 8)
        let document = try document(for: WorksheetBuilder().build(from: text))

        #expect(document.numberOfPages > 1)
    }

    @Test("the page carries the grid of the cells and no label")
    func thePageCarriesTheGridAndNoLabel() throws {
        let document = try document(for: sheet)
        let page = try #require(document.page(at: 1))
        let bitmap = Bitmap(page)

        #expect(bitmap.hasGreen)
        #expect(bitmap.hasInk)
        #expect(!bitmap.hasRed)
    }

    @Test("every page of a long worksheet is drawn")
    func everyPageIsDrawn() throws {
        let text = String(repeating: "天下田鸟家小桥片两见江莲尖夏边校", count: 8)
        let document = try document(for: WorksheetBuilder().build(from: text))

        for number in 1...document.numberOfPages {
            let page = try #require(document.page(at: number))
            #expect(Bitmap(page).hasInk)
        }
    }

    @Test("the pinyin is written under the character")
    func thePinyinIsUnderTheCharacter() throws {
        let document = try document(for: sheet)
        let page = try #require(document.page(at: 1))
        let bitmap = Bitmap(page)

        let borders = bitmap.greenBands()
        let cellTop = try #require(borders.first?.top)
        let cellBottom = try #require(borders.dropFirst().first?.bottom)
        let ink = bitmap.inkBands()
        let character = try #require(ink.first)
        let pinyin = try #require(ink.dropFirst().first)

        // The character is written in the cell, and the pinyin under it.
        #expect(character.top >= cellTop)
        #expect(pinyin.top >= cellBottom)
    }

    @Test("the page is the paper that was chosen")
    func thePageIsThePaperChosen() throws {
        let document = try document(for: sheet, layout: WorksheetLayout(paperSize: .letter))
        let box = document.page(at: 1)?.getBoxRect(.mediaBox)

        #expect(abs((box?.width ?? 0) - 612) < 1)
        #expect(abs((box?.height ?? 0) - 792) < 1)
    }

    @Test("the grid lines can be left out of the page")
    func theGridLinesCanBeLeftOut() throws {
        let document = try document(for: sheet, layout: WorksheetLayout(showsGridLines: false))
        let page = try #require(document.page(at: 1))
        let bitmap = Bitmap(page)

        #expect(!bitmap.hasGreen)
        #expect(bitmap.hasInk)
    }

    @Test("the pinyin of the page is coloured by its tone when the reader asks")
    func thePinyinOfThePageIsColouredByItsTone() throws {
        let coloured = try document(for: sheet, showsToneColors: true)
        let plain = try document(for: sheet)

        // The page carries the same colours as the sheet on the screen: the
        // first tone is red, and the pinyin is grey when the colours are off.
        #expect(Bitmap(try #require(coloured.page(at: 1))).hasRed)
        #expect(!Bitmap(try #require(plain.page(at: 1))).hasRed)
    }

    @Test("the pinyin can be left out of the page")
    func thePinyinCanBeLeftOutOfThePage() throws {
        let without = try document(for: sheet, showsPinyin: false)
        let withPinyin = try document(for: sheet)
        let page = try #require(without.page(at: 1))
        let bitmap = Bitmap(page)

        // The last green band is the bottom of the last row of cells; the
        // dashed line through the middle of the cells is a band of its own
        // above it.
        let cellBottom = try #require(bitmap.greenBands().last?.bottom)

        // The cells are still drawn, and nothing is written under them…
        #expect(bitmap.hasGreen)
        #expect(!bitmap.hasInk(below: cellBottom))

        // …where the page that carries the pinyin writes it there.
        let withBitmap = Bitmap(try #require(withPinyin.page(at: 1)))
        #expect(withBitmap.hasInk(below: try #require(withBitmap.greenBands().last?.bottom)))
    }

    // MARK: - Helpers

    private func document(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> CGPDFDocument {
        let data = try WorksheetPDF.data(
            for: worksheet,
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
        let provider = try #require(CGDataProvider(data: data as CFData))
        return try #require(CGPDFDocument(provider))
    }
}

/// The pixels of a page, drawn off screen.
private struct Bitmap {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    init(_ page: CGPDFPage) {
        let box = page.getBoxRect(.mediaBox)
        let scale: CGFloat = 1
        let width = Int(box.width * scale)
        let height = Int(box.height * scale)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        bytes.withUnsafeMutableBytes { raw in
            guard let context = CGContext(
                data: raw.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return }
            context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            context.saveGState()
            context.translateBy(x: -box.origin.x, y: -box.origin.y)
            context.drawPDFPage(page)
            context.restoreGState()
        }
        self.width = width
        self.height = height
        self.pixels = bytes
    }

    private func at(_ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int) {
        guard x >= 0, x < width, y >= 0, y < height else { return (255, 255, 255) }
        let row = height - 1 - y
        let offset = (row * width + x) * 4
        return (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]))
    }

    /// Whether the page carries the green of the grid.
    var hasGreen: Bool {
        for y in 0..<height where y % 3 == 0 {
            for x in 0..<width where x % 3 == 0 {
                let (r, g, b) = at(x, y)
                if g > r + 8 && g > b + 8 { return true }
            }
        }
        return false
    }

    /// Whether the page carries the red of a group label.
    var hasRed: Bool {
        for y in 0..<height where y % 2 == 0 {
            for x in 0..<width where x % 2 == 0 {
                let (r, g, b) = at(x, y)
                if r > g + 25 && r > b + 15 { return true }
            }
        }
        return false
    }

    /// Whether the page carries ink below a row counted from the top.
    func hasInk(below row: Int) -> Bool {
        // `at(_:_:)` counts its rows from the bottom of the page, and the
        // bands are counted from the top.
        for top in row..<height where top % 2 == 0 {
            for x in 0..<width where x % 2 == 0 {
                let (r, g, b) = at(x, height - 1 - top)
                if r < 160 && g < 160 && b < 160 { return true }
            }
        }
        return false
    }

    /// Whether the page carries ink.
    var hasInk: Bool {
        for y in 0..<height where y % 2 == 0 {
            for x in 0..<width where x % 2 == 0 {
                let (r, g, b) = at(x, y)
                if r < 160 && g < 160 && b < 160 { return true }
            }
        }
        return false
    }

    /// The bands of the page that carry the green of the grid, each with
    /// its top and bottom in rows counted from the top of the page.
    func greenBands() -> [(top: Int, bottom: Int)] {
        var rows: [Int] = []
        for y in 0..<height {
            var green = 0
            for x in 0..<width where x % 2 == 0 {
                let (r, g, b) = at(x, y)
                if g > r + 8 && g > b + 8 { green += 1 }
            }
            if green > width / 4 { rows.append(y) }
        }
        return bands(rows)
    }

    /// The bands of the page that carry ink, each with its top and bottom in
    /// rows counted from the top of the page.
    func inkBands() -> [(top: Int, bottom: Int)] {
        var rows: [Int] = []
        for y in 0..<height {
            var ink = false
            for x in 0..<width where !ink && x % 2 == 0 {
                let (r, g, b) = at(x, y)
                if r < 160 && g < 160 && b < 160 { ink = true }
            }
            if ink { rows.append(y) }
        }
        return bands(rows)
    }

    /// Groups the rows that carry a mark into bands of consecutive rows,
    /// with their top and bottom counted from the top of the page.
    private func bands(_ rows: [Int]) -> [(top: Int, bottom: Int)] {
        var result: [(top: Int, bottom: Int)] = []
        for row in rows {
            if let last = result.last, row - last.bottom <= 2 {
                result.removeLast()
                result.append((last.top, row + 1))
            } else {
                result.append((row, row + 1))
            }
        }
        // The rows are read from the bottom of the page; the bands are
        // reported from the top.
        return result
            .map { (top: height - $0.bottom, bottom: height - $0.top) }
            .sorted { $0.top < $1.top }
    }
}
