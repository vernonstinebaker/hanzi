import Foundation
import Observation

/// Which page the reader is on, and how they move between the pages.
@Observable
@MainActor
public final class PageNavigator {
    /// The page being shown.
    public private(set) var index: Int = 0
    /// How many pages there are.
    public let count: Int

    public init(count: Int) {
        self.count = max(0, count)
    }

    /// Whether there is a page after this one.
    public var hasNext: Bool { index + 1 < count }
    /// Whether there is a page before this one.
    public var hasPrevious: Bool { index > 0 }

    /// Turns to the next page, if there is one.
    public func goToNext() {
        if hasNext { index += 1 }
    }

    /// Turns to the page before, if there is one.
    public func goToPrevious() {
        if hasPrevious { index -= 1 }
    }

    /// Turns to a page, keeping inside the text.
    public func go(to page: Int) {
        index = min(max(0, page), max(0, count - 1))
    }
}
