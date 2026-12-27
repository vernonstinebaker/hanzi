#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Where text that is copied goes.
///
/// The system pasteboard is the one a reader expects: what is copied in
/// Hanzi is pasted in the app they paste into. A test brings a pasteboard of
/// its own, so that running the tests never writes over what the reader of
/// the tests has on their clipboard.
public struct WorksheetPasteboard {
    /// Writes the text to the pasteboard.
    public var copy: (String) -> Void

    public init(copy: @escaping (String) -> Void) {
        self.copy = copy
    }

    /// The pasteboard of the system.
    public static var system: WorksheetPasteboard {
        #if os(macOS)
        WorksheetPasteboard { text in
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }
        #elseif canImport(UIKit)
        WorksheetPasteboard { text in
            UIPasteboard.general.string = text
        }
        #else
        WorksheetPasteboard { _ in }
        #endif
    }
}
