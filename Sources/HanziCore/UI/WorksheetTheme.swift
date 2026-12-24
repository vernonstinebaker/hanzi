import SwiftUI
#if os(macOS)
import AppKit
#endif

extension Color {
    /// The colour as a drawing colour, for Core Graphics.
    public var drawingColor: CGColor {
        #if canImport(UIKit)
        return UIColor(self).cgColor
        #elseif canImport(AppKit)
        return NSColor(self).cgColor
        #else
        return CGColor(red: 0, green: 0, blue: 0, alpha: 1)
        #endif
    }
}

/// The colours of a worksheet.
///
/// The sizes are not here: they belong to the layout, which knows the paper
/// the worksheet is printed on.
public enum WorksheetTheme {
    /// The green of the grid lines in a printed worksheet.
    public static let grid = Color(red: 0.78, green: 0.86, blue: 0.78)
    /// The colour of the pinyin written under each character.
    public static let pinyin = Color(red: 0.20, green: 0.20, blue: 0.22)
    /// The colour of the character in the cell.
    public static let character = Color(red: 0.10, green: 0.10, blue: 0.12)
    /// The colour of the page behind the worksheet.
    public static let page = Color.white
    /// The colour of the page a text is read on: the warm off-white of a
    /// book rather than the white of office paper.
    public static let paper = Color(red: 0.98, green: 0.976, blue: 0.965)
    /// The colour of the empty practice cells.
    public static let empty = Color(red: 0.72, green: 0.72, blue: 0.74)
}

/// The typeface used for characters and pinyin.
public enum WorksheetFonts {
    /// The face for the characters themselves: the brush face of a Chinese
    /// writing book.
    public static let characterFontName = "Kaiti SC"

    /// The face for the pinyin: a handwriting face, the way the pinyin on a
    /// practice sheet is written by hand.
    public static let pinyinFontName = "Bradley Hand"

    /// The font for the characters themselves. A brush face matches a printed
    /// worksheet, and the system face stands in for it where it is missing.
    public static func character(size: CGFloat) -> Font {
        #if os(macOS)
        if hasFont(characterFontName) { return .custom(characterFontName, size: size) }
        #endif
        return .system(size: size)
    }

    /// The font for the pinyin, in a handwriting face where the system has
    /// one, and a rounded face where it does not.
    public static func pinyin(size: CGFloat) -> Font {
        #if os(macOS)
        if hasFont(pinyinFontName) { return .custom(pinyinFontName, size: size) }
        #endif
        return .system(size: size, weight: .medium, design: .rounded)
    }

    /// Whether the system has a face by that name.
    public static func hasFont(_ name: String) -> Bool {
        #if os(macOS)
        return NSFont(name: name, size: 12) != nil
        #else
        return false
        #endif
    }
}
