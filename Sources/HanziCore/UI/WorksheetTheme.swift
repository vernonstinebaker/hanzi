import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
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
    ///
    /// The lines are quiet: the squares are there to be written in, and the
    /// character is the thing the eye lands on. When the reader has asked
    /// the system for more contrast they are a deeper green, which is seen
    /// at three to one against the paper: a line that cannot be seen is not
    /// a line to write in.
    public static func grid(highContrast: Bool = false) -> Color {
        highContrast
            ? Color(red: 0.40, green: 0.58, blue: 0.40)
            : Color(red: 0.80, green: 0.88, blue: 0.80)
    }
    /// The colour of the pinyin written under each character.
    public static let pinyin = Color(red: 0.20, green: 0.20, blue: 0.22)
    /// The colour of the character in the cell.
    public static let character = Color(red: 0.10, green: 0.10, blue: 0.12)
    /// The colour of the page behind the worksheet.
    public static let page = Color.white
    /// The colour of the page a text is read on: the warm off-white of a
    /// book rather than the white of office paper, `#FAF8F5`.
    public static let paper = Color(red: 250 / 255, green: 248 / 255, blue: 245 / 255)
    /// The colour of the pinyin under a character of the reading column: it
    /// sits back from the character it belongs to.
    ///
    /// It is the smallest text on the sheet, and black at 55% is as quiet as
    /// a colour that can still be read can be. When the reader has asked the
    /// system for more contrast it is black at 78%.
    public static func readingPinyin(highContrast: Bool = false) -> Color {
        Color.black.opacity(highContrast ? 0.78 : 0.55)
    }
    /// The colour of the canvas the sheet of paper lies on.
    ///
    /// In the light appearance the canvas is a shade darker than the paper,
    /// so that the sheet stands out from it instead of melting into it.
    public static var canvas: Color {
        #if os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                ? NSColor.underPageBackgroundColor
                : NSColor(red: 0.914, green: 0.910, blue: 0.898, alpha: 1)
        })
        #elseif canImport(UIKit)
        // The desk is the same warm grey on the phone as on the Mac: the
        // system's own grouped background is cooler and lighter, and the
        // paper then melts into it.
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? .systemGroupedBackground
                : UIColor(red: 0.914, green: 0.910, blue: 0.898, alpha: 1)
        })
        #else
        Color.gray.opacity(0.2)
        #endif
    }
    /// The canvas of the light appearance, as a colour of its own so that it
    /// can be looked at.
    public static let canvasLight = Color(red: 0.914, green: 0.910, blue: 0.898)
    /// The colour of the empty practice cells.
    public static let empty = Color(red: 0.72, green: 0.72, blue: 0.74)

    /// The colour of a tone, when the reader has asked for tone colours.
    ///
    /// The four tones are four hues that stay apart from one another and
    /// from the green of the grid: red, green, blue and violet. A syllable
    /// with no tone of its own keeps the colour it is written in when the
    /// colours are off.
    public static func tone(_ tone: Int, otherwise: Color) -> Color {
        switch tone {
        case 1: Color(red: 0.75, green: 0.22, blue: 0.17)
        case 2: Color(red: 0.122, green: 0.478, blue: 0.298)
        case 3: Color(red: 0.16, green: 0.42, blue: 0.69)
        case 4: Color(red: 0.48, green: 0.27, blue: 0.60)
        default: otherwise
        }
    }
}

/// The typeface used for characters and pinyin.
public enum WorksheetFonts {
    /// The face for the characters themselves: the brush face of a Chinese
    /// writing book.
    public static let characterFontName = "Kaiti SC"

    /// The face for the pinyin: the rounded system face, which is calm under
    /// the brush face of the characters and stays legible when it is small.
    ///
    /// The name is the one the system gives the face; where the system does
    /// not answer to it, the rounded design of the system font stands in.
    public static let pinyinFontName = "SFProRounded-Medium"

    /// The font for the characters themselves. A brush face matches a printed
    /// worksheet, and the system face stands in for it where it is missing.
    public static func character(size: CGFloat) -> Font {
        #if os(macOS)
        if hasCharacterFont { return .custom(characterFontName, size: size) }
        #endif
        return .system(size: size, weight: .regular)
    }

    /// The font for the pinyin, in the rounded face of the system.
    public static func pinyin(size: CGFloat) -> Font {
        #if os(macOS)
        if hasPinyinFont { return .custom(pinyinFontName, size: size) }
        #endif
        return .system(size: size, weight: .medium, design: .rounded)
    }

    /// Whether the system has the brush face. Asked once: a page holds
    /// hundreds of characters, and asking the system for a face every time
    /// one is drawn is asking the same question hundreds of times.
    private static let hasCharacterFont = hasFont(characterFontName)
    /// Whether the system has the rounded face. Asked once, for the same
    /// reason.
    private static let hasPinyinFont = hasFont(pinyinFontName)

    /// Whether the system has a face by that name.
    public static func hasFont(_ name: String) -> Bool {
        #if os(macOS)
        return NSFont(name: name, size: 12) != nil
        #elseif canImport(UIKit)
        return UIFont(name: name, size: 12) != nil
        #else
        return false
        #endif
    }

    /// The height of a line of characters at that size, in the face the app
    /// draws them in.
    ///
    /// The layout measures the face rather than guessing a multiple of the
    /// size, so that a sheet cut to fit the paper really does fit it.
    public static func characterLineHeight(for size: CGFloat) -> CGFloat {
        #if os(macOS)
        let font = NSFont(name: characterFontName, size: size) ?? NSFont.systemFont(ofSize: size)
        return font.ascender - font.descender + font.leading
        #elseif canImport(UIKit)
        let font = UIFont(name: characterFontName, size: size) ?? UIFont.systemFont(ofSize: size)
        return font.lineHeight
        #else
        return size * 1.4
        #endif
    }
}
