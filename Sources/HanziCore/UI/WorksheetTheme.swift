import SwiftUI

/// The colours and metrics of a worksheet.
public enum WorksheetTheme {
    /// The green of the grid lines in a printed worksheet.
    public static let grid = Color(red: 0.78, green: 0.86, blue: 0.78)
    /// The red of the group label in the left margin.
    public static let label = Color(red: 0.55, green: 0.25, blue: 0.30)
    /// The colour of the pinyin above each character.
    public static let pinyin = Color(red: 0.20, green: 0.20, blue: 0.22)
    /// The colour of the character in the cell.
    public static let character = Color(red: 0.10, green: 0.10, blue: 0.12)
    /// The colour of the page behind the worksheet.
    public static let page = Color.white
    /// The colour of the empty practice cells.
    public static let empty = Color(red: 0.72, green: 0.72, blue: 0.74)

    /// The width of one character cell.
    public static let cellWidth: CGFloat = 46
    /// The height of the pinyin line above a cell.
    public static let pinyinHeight: CGFloat = 20
    /// The height of a character cell.
    public static let cellHeight: CGFloat = 46
    /// The width of the left margin that holds the group label.
    public static let marginWidth: CGFloat = 26
}

/// The typeface used for characters and pinyin.
public enum WorksheetFonts {
    /// The font for the characters themselves. A brush or regular script face
    /// matches a printed worksheet.
    public static func character(size: CGFloat) -> Font {
        #if os(macOS)
        if Font.custom("Kaiti SC", size: size) != nil { return .custom("Kaiti SC", size: size) }
        #endif
        return .system(size: size)
    }

    /// The font for the pinyin, in a rounded face that reads like the
    /// handwriting on a practice sheet.
    public static func pinyin(size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
}
