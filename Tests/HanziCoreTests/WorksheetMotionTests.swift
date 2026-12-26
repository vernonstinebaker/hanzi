import SwiftUI
import Testing
@testable import HanziCore

/// The motion of the app, and what is left of it when the reader has asked
/// the system for less motion.
@Suite("The motion of a page turn")
struct WorksheetMotionTests {
    @Test("a page turn is animated")
    func aPageTurnIsAnimated() {
        #expect(WorksheetMotion.pageTurn(reduceMotion: false) != nil)
    }

    @Test("a page turn is not animated when the reader has asked for less motion")
    func aPageTurnIsNotAnimatedWhenMotionIsReduced() {
        #expect(WorksheetMotion.pageTurn(reduceMotion: true) == nil)
    }
}
