#if os(macOS)
import AppKit
import SwiftUI

/// Reports a two finger swipe on the trackpad, so that the reader can turn
/// the page with a swipe of their fingers.
public struct TrackpadSwipe: NSViewRepresentable {
    /// How far the swipe turned: positive for the next page.
    let onSwipe: (Int) -> Void

    public init(onSwipe: @escaping (Int) -> Void) {
        self.onSwipe = onSwipe
    }

    public func makeNSView(context: Context) -> NSView {
        let view = SwipeView()
        view.onSwipe = onSwipe
        return view
    }

    public func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? SwipeView)?.onSwipe = onSwipe
    }

    /// A view that hears the swipe the trackpad sends.
    private final class SwipeView: NSView {
        var onSwipe: (Int) -> Void = { _ in }

        override func swipe(with event: NSEvent) {
            // A swipe to the left turns to the next page.
            guard abs(event.deltaX) > 0.1 else { return }
            onSwipe(event.deltaX < 0 ? 1 : -1)
        }
    }
}
#endif
