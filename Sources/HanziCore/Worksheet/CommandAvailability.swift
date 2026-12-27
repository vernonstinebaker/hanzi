import CoreGraphics

/// The zoom of a page: how large it is drawn against the paper it is printed
/// on, and the step a command takes.
///
/// The session clamps a zoom to these ends and the commands are offered only
/// while a step would change the page. Both read these numbers, so a command
/// that is offered always does something.
public enum WorksheetZoom {
    /// The most the page can be magnified.
    public static let largest: CGFloat = 4
    /// The least the page can be shrunk.
    public static let smallest: CGFloat = 0.25
    /// What a step up multiplies the zoom by, and a step down divides it by.
    public static let step: CGFloat = 1.25

    /// The zoom a step up from a zoom gives.
    public static func up(from zoom: CGFloat) -> CGFloat {
        min(largest, zoom * step)
    }

    /// The zoom a step down from a zoom gives.
    public static func down(from zoom: CGFloat) -> CGFloat {
        max(smallest, zoom / step)
    }
}

/// What the controls of a window may offer, from the text it shows.
///
/// A control that would change nothing is disabled rather than left looking
/// as though it would do something: the button that prints with no text on
/// the page, the chevron that turns to a page that is not there. What may be
/// offered is decided here, in the model, so that it is tested: a view
/// cannot be asked what it offers.
///
/// The controls of the window are laid out again whenever the text changes,
/// so they follow this. The items of the menu bar do not: they are built once
/// and are not rebuilt when the text changes, so no command of the Mac is
/// gated by it.
public struct CommandAvailability: Equatable, Sendable {
    /// Whether there is a page before the one being read.
    public var canTurnToFirstPage: Bool
    /// Whether there is a page before the one being read.
    public var canTurnToPreviousPage: Bool
    /// Whether there is a page after the one being read.
    public var canTurnToNextPage: Bool
    /// Whether there is a page after the one being read.
    public var canTurnToLastPage: Bool
    /// Whether there is a text to print.
    public var canPrint: Bool
    /// Whether the pinyin is shown, and so can be coloured by tone.
    public var canColourPinyinByTone: Bool
    /// Whether a step up would show the page larger than it is shown.
    public var canZoomIn: Bool
    /// Whether a step down would show the page smaller than it is shown.
    public var canZoomOut: Bool
    /// Whether the page is shown at a size other than the one it is printed at.
    public var canZoomToActualSize: Bool
    /// Whether the page is shown at a size the reader chose.
    public var canZoomToFit: Bool

    /// - Parameters:
    ///   - pageCount: how many pages the text has.
    ///   - index: the page being read.
    ///   - showsPinyin: whether the pinyin is shown.
    ///   - zoom: the zoom the reader chose, or `nil` when the page is fitted
    ///     to the window.
    ///   - steppedFrom: the zoom a step is taken from: the zoom the reader
    ///     chose, or the scale the canvas fitted a page at.
    public init(
        pageCount: Int,
        index: Int,
        showsPinyin: Bool,
        zoom: CGFloat?,
        steppedFrom: CGFloat
    ) {
        let hasPages = pageCount > 0
        let hasPagesToTurnTo = pageCount > 1
        canTurnToFirstPage = hasPagesToTurnTo && index > 0
        canTurnToPreviousPage = hasPagesToTurnTo && index > 0
        canTurnToNextPage = hasPagesToTurnTo && index + 1 < pageCount
        canTurnToLastPage = hasPagesToTurnTo && index + 1 < pageCount
        canPrint = hasPages
        canColourPinyinByTone = showsPinyin

        // A step is offered when it would give a zoom other than the one the
        // reader has: a step that is clamped to the end it has already
        // reached changes nothing.
        canZoomIn = hasPages && WorksheetZoom.up(from: steppedFrom) != zoom
        canZoomOut = hasPages && WorksheetZoom.down(from: steppedFrom) != zoom
        canZoomToActualSize = hasPages && zoom != 1
        canZoomToFit = hasPages && zoom != nil
    }
}
