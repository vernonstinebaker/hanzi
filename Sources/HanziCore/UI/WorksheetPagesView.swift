import SwiftUI

/// The pages of the text being written out.
///
/// Every page is a sheet of paper: as wide as the paper the reader has
/// chosen, and drawn smaller when the screen is narrower than the paper.
/// In continuous mode every page is in one long scroll, with a short line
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
        if session.pages.contains(where: { !$0.worksheet.isEmpty }) {
            switch session.navigation {
            case .continuous:
                ContinuousPagesView(
                    session: session,
                    layout: layout,
                    display: PageDisplay(session.settings)
                )
            case .paged:
                PagedPagesView(
                    session: session,
                    layout: layout,
                    display: PageDisplay(session.settings)
                )
            }
        } else {
            WorksheetEmptyView()
        }
    }
}

/// Every page, in one long scroll, with a short line between them.
private struct ContinuousPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay

    var body: some View {
        ScrollView {
            // The pages are built as they come into view: a text with
            // eighty-one chapters does not draw all of them at once.
            LazyVStack(spacing: 0) {
                ForEach(session.pages) { page in
                    WorksheetPageView(page: page, layout: layout, display: display)
                    if page.id < session.pages.count - 1 {
                        // A short rule, not one that runs the width of the
                        // window.
                        Rectangle()
                            .fill(Color.secondary.opacity(0.18))
                            .frame(width: 160, height: 1)
                            .padding(.vertical, 22)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// One page at a time.
private struct PagedPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay

    #if canImport(UIKit)
    var body: some View {
        TabView(selection: $session.selectedPage) {
            ForEach(session.pages) { page in
                WorksheetPageView(page: page, layout: layout, display: display)
                    .tag(page.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }
    #else
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if session.pages.indices.contains(session.index) {
                    WorksheetPageView(
                        page: session.pages[session.index],
                        layout: layout,
                        display: display
                    )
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

/// One sheet of paper with the text on it.
private struct WorksheetPageView: View {
    let page: WorksheetPage
    let layout: WorksheetLayout
    let display: PageDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !page.title.isEmpty {
                Text(page.title)
                    .font(.system(size: max(13, 14 * layout.scale), weight: .semibold))
                    .foregroundStyle(WorksheetTheme.character.opacity(0.75))
                    .padding(.horizontal, layout.margin * layout.scale)
                    .padding(.top, layout.margin * layout.scale)
                    .padding(.bottom, layout.readingLineSpacing)
            }

            if display.showsGrid {
                WorksheetView(worksheet: page.worksheet, layout: layout)
            } else {
                ReadingTextView(
                    worksheet: page.worksheet,
                    layout: layout,
                    showsPinyin: display.showsPinyin,
                    showsToneColors: display.showsToneColors
                )
                .frame(width: layout.readingColumnWidth, alignment: .leading)
                .padding(.horizontal, side)
                .padding(.bottom, layout.margin * layout.scale)
            }
        }
        .frame(width: layout.paperSize.width * layout.scale, alignment: .top)
        .background(WorksheetTheme.paper)
    }

    /// The margin that centres the reading column on the page.
    private var side: CGFloat {
        max(0, (layout.paperSize.width * layout.scale - layout.readingColumnWidth) / 2)
    }
}

/// What to show when there is no worksheet yet.
private struct WorksheetEmptyView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No text yet", systemImage: "character.book.closed")
        } description: {
            Text("Type or paste some Chinese, read a picture, or choose a text from the library.")
        }
    }
}
