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
        if session.pages.contains(where: { !$0.worksheet.isEmpty }) {
            switch session.navigation {
            case .continuous:
                ContinuousPagesView(session: session, layout: layout)
            case .paged:
                PagedPagesView(session: session, layout: layout)
            }
        } else {
            WorksheetEmptyView()
        }
    }
}

/// Every page, in one long scroll, with a line between them.
private struct ContinuousPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(session.pages) { page in
                    WorksheetPageView(page: page, layout: layout)
                    if page.id < session.pages.count - 1 {
                        Divider()
                            .background(Color.secondary.opacity(0.3))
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

    #if canImport(UIKit)
    var body: some View {
        TabView(selection: $session.selectedPage) {
            ForEach(session.pages) { page in
                WorksheetPageView(page: page, layout: layout)
                    .tag(page.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }
    #else
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let page = session.pages.indices.contains(session.index) ? session.pages[session.index] : nil {
                    WorksheetPageView(page: page, layout: layout)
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

/// One sheet of paper with the worksheet on it.
private struct WorksheetPageView: View {
    let page: WorksheetPage
    let layout: WorksheetLayout

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The margin above the grid, where the name of the text stands.
            HStack(spacing: 6) {
                if !page.title.isEmpty {
                    Text(page.title)
                        .font(.system(size: 12 * layout.scale, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .frame(height: layout.margin * layout.scale)
            .padding(.horizontal, layout.margin * layout.scale)

            WorksheetView(worksheet: page.worksheet, layout: layout)
        }
        .frame(width: layout.paperSize.width * layout.scale, alignment: .top)
        .background(WorksheetTheme.page)
    }
}

/// What to show when there is no worksheet yet.
private struct WorksheetEmptyView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No worksheet yet", systemImage: "character.book.closed")
        } description: {
            Text("Type or paste some Chinese, read a picture, or choose a text from the library.")
        }
    }
}
