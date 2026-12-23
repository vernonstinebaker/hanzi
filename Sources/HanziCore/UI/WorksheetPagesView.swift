import SwiftUI

/// The pages of the text being written out.
///
/// Every page is a sheet of paper: as wide as the paper the reader has
/// chosen, and drawn smaller when the screen is narrower than the paper.
/// In continuous mode every page is in one long scroll, with a thin line
/// between them. In paged mode one page is shown at a time: the reader turns
/// the pages with the arrow keys on the Mac, or with a swipe on the phone.
public struct WorksheetPagesView: View {
    /// The model the pages come from.
    @Bindable var session: WorksheetSession

    public init(session: WorksheetSession) {
        self.session = session
    }

    public var body: some View {
        GeometryReader { proxy in
            content(layout: session.layout.scaled(toFit: proxy.size.width))
        }
    }

    /// The pages, or the reason there are none.
    @ViewBuilder
    private func content(layout: WorksheetLayout) -> some View {
        if session.worksheets.contains(where: { !$0.isEmpty }) {
            switch session.navigation {
            case .continuous:
                continuous(layout: layout)
            case .paged:
                paged(layout: layout)
            }
        } else {
            ContentUnavailableView {
                Label("No worksheet yet", systemImage: "character.book.closed")
            } description: {
                Text("Type or paste some Chinese, read a picture, or choose a text from the library.")
            }
        }
    }

    /// Every page, in one long scroll.
    private func continuous(layout: WorksheetLayout) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(session.worksheets.enumerated()), id: \.offset) { number, worksheet in
                    page(worksheet, number: number, layout: layout)
                    if number < session.worksheets.count - 1 {
                        Divider()
                            .background(Color.secondary.opacity(0.3))
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// The page being shown.
    private var index: Binding<Int> {
        Binding(
            get: { session.index },
            set: { session.go(to: $0) }
        )
    }

    /// One sheet of paper with the worksheet on it.
    private func page(_ worksheet: Worksheet, number: Int, layout: WorksheetLayout) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // The margin above the grid, where the name of the text stands.
            HStack(spacing: 6) {
                if let title = title(of: number) {
                    Text(title)
                        .font(.system(size: 12 * layout.scale, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .frame(height: layout.margin * layout.scale)
            .padding(.horizontal, layout.margin * layout.scale)

            WorksheetView(worksheet: worksheet, layout: layout)
        }
        .frame(width: layout.paperSize.width * layout.scale, alignment: .top)
        .background(WorksheetTheme.page)
    }

    /// The name of a page, when the text has more than one.
    private func title(of number: Int) -> String? {
        guard session.document.pages.count > 1,
              session.document.pages.indices.contains(number) else { return nil }
        return session.document.pages[number].title
    }

    #if canImport(UIKit)
    /// One page at a time, turned with a swipe.
    private func paged(layout: WorksheetLayout) -> some View {
        TabView(selection: index) {
            ForEach(Array(session.worksheets.enumerated()), id: \.offset) { number, worksheet in
                page(worksheet, number: number, layout: layout)
                    .tag(number)
                }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }
    #else
    /// One page at a time, turned with the arrow keys or a swipe of the
    /// trackpad.
    private func paged(layout: WorksheetLayout) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                if let worksheet = session.worksheet {
                    page(worksheet, number: session.index, layout: layout)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .focusable()
        .onKeyPress(.leftArrow) {
            session.turnToPreviousPage()
            return .handled
        }
        .onKeyPress(.rightArrow) {
            session.turnToNextPage()
            return .handled
        }
        .background {
            if session.settings.swipesTurnPages {
                TrackpadSwipe { turn in
                    if turn > 0 { session.turnToNextPage() } else { session.turnToPreviousPage() }
                }
            }
        }
    }
    #endif
}
