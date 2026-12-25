import CoreGraphics
import Foundation

/// How the pages of a text are shown.
public enum NavigationMode: String, CaseIterable, Sendable, Identifiable, Codable {
    /// Every page in one long scroll, with a line between them.
    case continuous
    /// One page at a time.
    case paged

    public var id: String { rawValue }

    /// The name shown in the settings.
    public var name: LocalizedStringResource {
        switch self {
        case .continuous: "Scroll"
        case .paged: "Turn pages"
        }
    }
}

/// What the reader has chosen in the settings.
public struct WorksheetSettings: Sendable, Equatable, Codable {
    /// How the pages are shown.
    public var navigation: NavigationMode
    /// Whether a two finger swipe turns the page on the Mac.
    public var swipesTurnPages: Bool
    /// The paper the worksheet is printed on.
    public var paperSize: PaperSize
    /// The size of one character cell, in points.
    public var characterSize: CGFloat
    /// Whether the lines of the cells are drawn.
    public var showsGridLines: Bool
    /// Whether the text is shown as a worksheet of squares to write in, or
    /// as a page to read.
    public var showsGrid: Bool
    /// Whether the pinyin is written under the characters.
    public var showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    public var showsToneColors: Bool
    /// How much the page is magnified, or `nil` when the whole page is
    /// fitted to the window.
    public var zoom: CGFloat?

    public init(
        navigation: NavigationMode = .continuous,
        swipesTurnPages: Bool = true,
        paperSize: PaperSize = .a4,
        characterSize: CGFloat = WorksheetLayout.standard.characterSize,
        showsGridLines: Bool = true,
        showsGrid: Bool = false,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false,
        zoom: CGFloat? = nil
    ) {
        self.navigation = navigation
        self.swipesTurnPages = swipesTurnPages
        self.paperSize = paperSize
        self.characterSize = characterSize
        self.showsGridLines = showsGridLines
        self.showsGrid = showsGrid
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
        self.zoom = zoom
    }

    /// The layout these settings describe.
    public var layout: WorksheetLayout {
        WorksheetLayout(
            paperSize: paperSize,
            characterSize: characterSize,
            showsGridLines: showsGridLines
        )
    }

    /// The settings a reader starts with.
    public static let standard = WorksheetSettings()
}

/// What the reader has chosen to see on a page.
public struct PageDisplay: Sendable, Equatable {
    /// Whether the page is a worksheet of squares to write in, or a page to
    /// read.
    public var showsGrid: Bool
    /// Whether the pinyin is written under the characters.
    public var showsPinyin: Bool
    /// Whether the pinyin is coloured by its tone.
    public var showsToneColors: Bool

    public init(showsGrid: Bool = false, showsPinyin: Bool = true, showsToneColors: Bool = false) {
        self.showsGrid = showsGrid
        self.showsPinyin = showsPinyin
        self.showsToneColors = showsToneColors
    }

    /// The display the reader has chosen in the settings.
    public init(_ settings: WorksheetSettings) {
        self.showsGrid = settings.showsGrid
        self.showsPinyin = settings.showsPinyin
        self.showsToneColors = settings.showsToneColors
    }
}

/// Keeps the settings between launches.
public struct SettingsStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "hanzi.settings") {
        self.defaults = defaults
        self.key = key
    }

    /// The settings the reader has chosen.
    public func load() -> WorksheetSettings {
        guard let data = defaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(WorksheetSettings.self, from: data) else {
            return .standard
        }
        return settings
    }

    /// Remembers the settings.
    public func save(_ settings: WorksheetSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
