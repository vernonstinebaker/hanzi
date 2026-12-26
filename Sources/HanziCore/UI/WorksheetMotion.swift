import SwiftUI

/// The motion of the app.
///
/// The app moves very little: a page turn is the one thing that moves, and
/// it is a short cross-fade that can be interrupted by the next turn. When
/// the reader has asked the system for less motion, the page is simply
/// there.
public enum WorksheetMotion {
    /// The animation of a page turn, or none at all when the reader has
    /// asked the system for less motion.
    public static func pageTurn(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .default
    }
}
