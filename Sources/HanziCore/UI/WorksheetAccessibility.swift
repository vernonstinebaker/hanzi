import Foundation
import SwiftUI

/// What a screen reader says for a character and the pinyin written under
/// it.
///
/// A character and its pinyin are drawn as two pieces of text, and a screen
/// reader would read them as two strings that have nothing to do with each
/// other. The label says them as one thing: the character, the punctuation
/// written with it, the pinyin, and the tone the pinyin carries.
public enum WorksheetAccessibility {
    /// The label of one cell, or of an empty square.
    public static func label(for cell: WorksheetCell?) -> String {
        guard let cell else { return "Empty square" }

        var parts = [String(cell.character) + cell.trailing]
        if !cell.pinyin.isEmpty {
            parts.append(cell.pinyin)
            if let syllable = cell.syllable {
                parts.append(toneName(syllable.tone))
            }
        }
        return parts.joined(separator: ", ")
    }

    /// The name of a tone, as it is taught.
    public static func toneName(_ tone: Int) -> String {
        switch tone {
        case 1: "first tone"
        case 2: "second tone"
        case 3: "third tone"
        case 4: "fourth tone"
        default: "neutral tone"
        }
    }

    /// Says what the app has just said, so that a reader who is listening
    /// hears a message that is shown under the page or in the bar.
    ///
    /// A message that is only drawn is a message a reader using VoiceOver
    /// never gets: the app read a file, or could not, and said nothing.
    public static func announce(_ message: String) {
        guard !message.isEmpty else { return }
        AccessibilityNotification.Announcement(message).post()
    }
}

public extension View {
    /// Announces every message the app shows as it is shown.
    func announcesStatus(_ status: String) -> some View {
        onChange(of: status) { _, message in
            WorksheetAccessibility.announce(message)
        }
    }
}
