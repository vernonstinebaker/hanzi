import CoreGraphics
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
@testable import HanziCore

@Suite("Worksheet rendering")
@MainActor
struct WorksheetRenderingTests {
    // MARK: - Colours

    @Test("the grid is the pale green of a printed worksheet")
    func gridIsPaleGreen() {
        let (r, g, b) = components(WorksheetTheme.grid)

        #expect(g > r)
        #expect(g > b)
        #expect(r > 0.6)
        #expect(g > 0.75)
    }

    @Test("the group label is the muted red of a printed worksheet")
    func labelIsMutedRed() {
        let (r, g, b) = components(WorksheetTheme.label)

        #expect(r > g)
        #expect(r > b)
        #expect(r > 0.4)
        #expect(r < 0.8)
        #expect(g < 0.4)
    }

    @Test("the character face is the brush face a printed worksheet uses")
    func characterFace() {
        #expect(WorksheetFonts.characterFontName == "Kaiti SC")
    }

    @Test("the pinyin is written in a handwriting face")
    func pinyinFace() {
        #expect(WorksheetFonts.pinyinFontName == "Bradley Hand")
    }

    #if os(macOS)
    @Test("the faces of a printed worksheet are installed")
    func facesAreInstalled() {
        #expect(WorksheetFonts.hasFont(WorksheetFonts.characterFontName))
        #expect(WorksheetFonts.hasFont(WorksheetFonts.pinyinFontName))
    }
    #endif

    @Test("the margin caption names the group by 介音")
    func marginCaptionText() {
        #expect(WorksheetTheme.groupCaption == "介音")
    }

    // MARK: - The cell

    @Test("a cell draws a border and the dashed cross of a 田字格")
    func cellDrawsTheGrid() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let bitmap = render(WorksheetCellView(cell: cell).frame(width: Double(WorksheetTheme.cellWidth), height: WorksheetTheme.cellHeight))
        let side = Double(WorksheetTheme.cellWidth)
        let middle = side / 2

        // The border runs along the edges of the cell.
        #expect(bitmap.hasGreen(in: Rect(x: 0, y: 0, width: 3, height: 3)))
        #expect(bitmap.hasGreen(in: Rect(x: side - 3, y: 0, width: 3, height: 3)))

        // The cross runs through the middle of the cell.
        #expect(bitmap.hasGreen(in: Rect(x: middle - 3, y: 2, width: 7, height: 6)))
        #expect(bitmap.hasGreen(in: Rect(x: 2, y: middle - 3, width: 6, height: 7)))

        // The corners of the cell are left plain.
        #expect(!bitmap.hasGreen(in: Rect(x: 6, y: 6, width: 6, height: 6)))
    }

    @Test("a blank practice cell draws the grid and nothing else")
    func blankCellDrawsOnlyTheGrid() {
        let bitmap = render(WorksheetCellView(cell: nil, isPractice: true).frame(width: Double(WorksheetTheme.cellWidth), height: WorksheetTheme.cellHeight))

        #expect(bitmap.hasGreen(in: Rect(x: 0, y: 0, width: 3, height: 3)))
        #expect(!bitmap.hasGreen(in: Rect(x: 6, y: 6, width: 6, height: 6)))
        #expect(!bitmap.hasInkAnywhere())
    }

    @Test("the character is written in the middle of the cell")
    func characterIsInTheCell() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let bitmap = render(WorksheetCellView(cell: cell).frame(width: Double(WorksheetTheme.cellWidth), height: WorksheetTheme.cellHeight))
        let side = Double(WorksheetTheme.cellWidth)

        #expect(bitmap.hasInk(in: Rect(x: side / 2 - 10, y: side / 2 - 10, width: 20, height: 20)))
    }

    // MARK: - The row

    @Test("the pinyin is written above the character")
    func pinyinIsAboveTheCharacter() {
        let cell = WorksheetCell(id: 0, character: "天", pinyin: "tiān", syllable: nil, isPolyphonic: false, context: "")
        let row = WorksheetRow(id: 0, cells: [cell])
        let bitmap = render(WorksheetRowView(row: row, cellCount: 1).frame(width: Double(WorksheetTheme.cellWidth), height: WorksheetTheme.pinyinHeight + WorksheetTheme.cellHeight))

        let pinyinHeight = Double(WorksheetTheme.pinyinHeight)
        let cellHeight = Double(WorksheetTheme.cellHeight)

        // The pinyin is ink in the band above the cells, and the character is
        // ink in the cells themselves.
        #expect(bitmap.hasInk(in: Rect(x: 0, y: 0, width: Double(WorksheetTheme.cellWidth), height: pinyinHeight)))
        #expect(bitmap.hasInk(in: Rect(x: 0, y: pinyinHeight, width: Double(WorksheetTheme.cellWidth), height: cellHeight)))
    }

    // MARK: - The group

    @Test("the group names its medial in the left margin")
    func groupNamesItsMedialInTheMargin() {
        let sheet = WorksheetBuilder().build(from: "天下坐全")
        let bitmap = render(WorksheetGroupView(group: sheet.groups[1], cellCount: 8))
        let margin = Double(WorksheetTheme.marginWidth)
        let pinyinHeight = Double(WorksheetTheme.pinyinHeight)

        // The medial is written in the margin beside the pinyin line.
        #expect(bitmap.hasRed(in: Rect(x: 0, y: 0, width: margin, height: pinyinHeight)))
    }

    @Test("the margin caption sits beside the first row of characters")
    func marginCaptionSitsBesideTheFirstRow() {
        let sheet = WorksheetBuilder().build(from: "天下坐全")
        let bitmap = render(WorksheetGroupView(group: sheet.groups[0], cellCount: 8))
        let margin = Double(WorksheetTheme.marginWidth)
        let pinyinHeight = Double(WorksheetTheme.pinyinHeight)

        // The margin carries two marks: the medial on the pinyin line, and the
        // caption 介音 on the line of characters below it.
        let marginRect = Rect(x: 0, y: 0, width: margin, height: Double(bitmap.height) / bitmap.scale)
        let marks = bitmap.redClusters(in: marginRect)

        #expect(marks.count == 2)
        #expect(marks.first?.bottom ?? .infinity <= pinyinHeight)
        #expect(marks.last?.top ?? -.infinity >= pinyinHeight)
    }

    // MARK: - Helpers

    /// The red, green, and blue of a colour, in the sRGB space.
    private func components(_ color: Color) -> (r: Double, g: Double, b: Double) {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
        #elseif canImport(AppKit)
        let converted = NSColor(color).usingColorSpace(.sRGB) ?? .white
        return (Double(converted.redComponent), Double(converted.greenComponent), Double(converted.blueComponent))
        #else
        return (0, 0, 0)
        #endif
    }

    /// Draws a view off screen and returns the pixels.
    private func render(_ view: some View) -> Bitmap {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage else {
            Issue.record("the view did not render")
            return Bitmap(width: 0, height: 0, pixels: [], scale: 1)
        }
        return Bitmap(image, scale: Double(renderer.scale))
    }
}

/// A rectangle in the points of a view.
private struct Rect {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

/// The pixels of a rendered view.
private struct Bitmap {
    let width: Int
    let height: Int
    /// Red, green, blue, alpha bytes, top row first.
    let pixels: [UInt8]
    /// How many device pixels there are to a point.
    let scale: Double

    init(width: Int, height: Int, pixels: [UInt8], scale: Double) {
        self.width = width
        self.height = height
        self.pixels = pixels
        self.scale = scale
    }

    init(_ image: CGImage, scale: Double) {
        let width = image.width
        let height = image.height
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
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        self.init(width: width, height: height, pixels: bytes, scale: scale)
    }

    /// The colour at a point, measured in points from the top left.
    func at(_ x: Double, _ y: Double) -> (r: Int, g: Int, b: Int, a: Int) {
        let px = Int(x * scale)
        let py = Int(y * scale)
        guard px >= 0, px < width, py >= 0, py < height else { return (255, 255, 255, 255) }
        // The bitmap's first row is the top of the image.
        let offset = (py * width + px) * 4
        return (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]), Int(pixels[offset + 3]))
    }

    /// Whether a pixel carries the green tint of the grid.
    func isGreen(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && g > r && g >= b
    }

    /// Whether a pixel carries the red of a label.
    func isRed(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && r > g + 25 && r > b + 15
    }

    /// Whether a pixel carries ink. A transparent pixel carries no colour at
    /// all, however dark its channels are.
    func isInk(x: Double, y: Double) -> Bool {
        let (r, g, b, a) = at(x, y)
        return a > 200 && r < 160 && g < 160 && b < 160
    }

    private func pixels(in rect: Rect) -> [(x: Double, y: Double)] {
        var result: [(x: Double, y: Double)] = []
        let x0 = max(0, Int(rect.x)), x1 = min(width, Int((rect.x + rect.width) * Double(scale)))
        let y0 = max(0, Int(rect.y)), y1 = min(height, Int((rect.y + rect.height) * Double(scale)))
        for py in y0..<max(y0, y1) {
            for px in x0..<max(x0, x1) {
                result.append((Double(px) / scale, Double(py) / scale))
            }
        }
        return result
    }

    /// Whether any pixel of the rectangle carries the green of the grid.
    func hasGreen(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isGreen(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the rectangle carries the red of a label.
    func hasRed(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isRed(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the rectangle carries ink.
    func hasInk(in rect: Rect) -> Bool {
        pixels(in: rect).contains { isInk(x: $0.x, y: $0.y) }
    }

    /// Whether any pixel of the whole image carries ink.
    func hasInkAnywhere() -> Bool {
        hasInk(in: Rect(x: 0, y: 0, width: Double(width) / Double(scale), height: Double(height) / Double(scale)))
    }

    /// How many rows of the rectangle carry the red of a label.
    func redRowCount(in rect: Rect) -> Int {
        let rows = Set(pixels(in: rect).filter { isRed(x: $0.x, y: $0.y) }.map { Int($0.y * scale) })
        return rows.count
    }

    /// The bands of the rectangle that carry the red of a label, each with its
    /// top and bottom in points.
    ///
    /// Rows that are close together belong to the same mark: the strokes of a
    /// single letter are broken up by the anti-aliasing of the rendering.
    func redClusters(in rect: Rect) -> [(top: Double, bottom: Double)] {
        let rows = Set(pixels(in: rect).filter { isRed(x: $0.x, y: $0.y) }.map { Int($0.y * scale) }).sorted()
        var clusters: [(top: Double, bottom: Double)] = []
        for row in rows {
            if var last = clusters.last, row - Int(last.bottom * scale) <= 8 {
                clusters.removeLast()
                clusters.append((last.top, Double(row + 1) / scale))
            } else {
                clusters.append((Double(row) / scale, Double(row + 1) / scale))
            }
        }
        return clusters
    }
}
