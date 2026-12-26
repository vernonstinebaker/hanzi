import SwiftUI

/// The pages of the text being written out.
///
/// Every page is a sheet of paper: as wide and as tall as the paper the
/// reader has chosen, and drawn smaller when the window is smaller than the
/// paper. The sheet floats over the canvas with room around it. In continuous
/// mode every page is in one long scroll, with a short line between them. In
/// paged mode one page is shown at a time, whole: the reader turns the pages
/// with the arrow keys on the Mac, or with a swipe on the phone.
public struct WorksheetPagesView: View {
    /// The model the pages come from.
    @Bindable var session: WorksheetSession

    /// The room between the sheet of paper and the edge of the canvas.
    public static let canvasPadding: CGFloat = 40
    /// The corner of the sheet of paper.
    public static let sheetCornerRadius: CGFloat = 5

    public init(session: WorksheetSession) {
        self.session = session
    }

    public var body: some View {
        GeometryReader { proxy in
            content(in: proxy.size)
                // The session is told what a fitted page was drawn at, so
                // that a step up from fit starts from the page the reader
                // is looking at.
                .onChange(of: fittedScale(in: proxy.size), initial: true) { _, scale in
                    session.fittedScale = scale
                }
        }
        .background(WorksheetTheme.canvas)
    }

    /// The scale a page is drawn at when the reader has chosen no zoom.
    private func fittedScale(in size: CGSize) -> CGFloat {
        switch session.navigation {
        case .continuous:
            session.layout.scaled(toFit: room(in: size).width).scale
        case .paged:
            session.layout
                .scaled(toFit: room(in: size), contentHeight: sheetHeight)
                .scale
        }
    }

    /// The pages, or the reason there are none.
    @ViewBuilder
    private func content(in size: CGSize) -> some View {
        if session.pages.contains(where: { !$0.worksheet.isEmpty }) {
            switch session.navigation {
            case .continuous:
                ContinuousPagesView(
                    session: session,
                    layout: session.layout.fitted(
                        toWidth: room(in: size).width,
                        zoom: session.settings.zoom
                    ),
                    display: PageDisplay(session.settings),
                    room: room(in: size)
                )
            case .paged:
                PagedPagesView(
                    session: session,
                    layout: session.layout.fitted(
                        to: room(in: size),
                        contentHeight: sheetHeight,
                        zoom: session.settings.zoom
                    ),
                    display: PageDisplay(session.settings),
                    room: room(in: size),
                    sheetHeight: sheetHeight
                )
            }
        } else {
            WorksheetEmptyView(state: WorksheetEmptyState(text: session.text))
        }
    }

    /// The height of the sheet being shown, on the paper.
    ///
    /// A worksheet is the whole sheet it is printed on; a page to read is
    /// only as tall as the text on it, and is fitted to the window as it is.
    private var sheetHeight: CGFloat {
        let paper = session.layout.onPaper
        guard !session.settings.showsGrid,
              session.pages.indices.contains(session.index) else {
            return paper.paperSize.height
        }
        let page = session.pages[session.index]
        return paper.readingSheetHeight(of: page.worksheet, isTitled: !page.title.isEmpty)
    }

    /// The room a sheet has on a canvas of that size.
    private func room(in size: CGSize) -> CGSize {
        CGSize(
            width: max(1, size.width - Self.canvasPadding * 2),
            height: max(1, size.height - Self.canvasPadding * 2)
        )
    }
}

/// Every page, in one long scroll, with a short line between them.
private struct ContinuousPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay
    /// The room a sheet has on the canvas.
    let room: CGSize

    var body: some View {
        // Both ways: a page zoomed wider than the window is panned across,
        // and not cut off at both edges.
        ScrollView([.vertical, .horizontal]) {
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
            // The pages are centred when they are narrower than the window,
            // and start where the window starts when they are wider.
            .frame(minWidth: room.width, alignment: .center)
            .padding(WorksheetPagesView.canvasPadding)
        }
        // The page at the top of the scroll is the page being read: the
        // window is named after it, and it is the page that is printed.
        .scrollPosition(id: Binding(
            get: { session.selectedPage },
            set: { if let page = $0 { session.selectedPage = page } }
        ))
    }
}

/// One page at a time, whole.
private struct PagedPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay
    /// The room the sheet has on the canvas.
    let room: CGSize
    /// How tall the sheet is on the paper.
    let sheetHeight: CGFloat

    /// The sheet as it is drawn, in the room it is drawn in.
    private var sheet: CGSize {
        CGSize(
            width: layout.paperSize.width * layout.scale,
            height: sheetHeight * layout.scale
        )
    }

    #if canImport(UIKit)
    var body: some View {
        TabView(selection: $session.selectedPage) {
            ForEach(session.pages) { page in
                pageView(page)
                    .tag(page.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    /// One page, panned when it is bigger than the screen.
    ///
    /// A page that fits is shown exactly as it was before, so that a swipe
    /// still turns the page. A page zoomed bigger than the screen is the
    /// one the reader has to move around in, and a drag moves it: the page
    /// is turned to again when it is fitted to the screen.
    @ViewBuilder
    private func pageView(_ page: WorksheetPage) -> some View {
        if WorksheetPanning.isNeeded(sheet: sheet, in: room) {
            ScrollView([.vertical, .horizontal]) {
                centred(page)
            }
        } else {
            centred(page)
        }
    }

    /// The page, centred on the canvas when it is smaller than the screen.
    private func centred(_ page: WorksheetPage) -> some View {
        WorksheetPageView(page: page, layout: layout, display: display)
            .frame(minWidth: room.width, minHeight: room.height, alignment: .center)
            .padding(WorksheetPagesView.canvasPadding)
    }
    #else
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if session.pages.indices.contains(session.index) {
                    WorksheetPageView(
                        page: session.pages[session.index],
                        layout: layout,
                        display: display
                    )
                    // A page turn is a short cross-fade that the next turn
                    // can interrupt. When the reader has asked the system
                    // for less motion, the page is simply there.
                    .id(session.index)
                    .transition(.opacity)
                    .animation(
                        WorksheetMotion.pageTurn(reduceMotion: reduceMotion),
                        value: session.index
                    )
                }
            }
            // The sheet is centred on the canvas when it is smaller than the
            // window, and scrolls when it is taller.
            .frame(maxWidth: .infinity, minHeight: room.height, alignment: .center)
            .padding(WorksheetPagesView.canvasPadding)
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
struct WorksheetPageView: View {
    let page: WorksheetPage
    let layout: WorksheetLayout
    let display: PageDisplay

    var body: some View {
        text
            // The text starts at the margin of the sheet, however short it is.
            .frame(width: layout.paperSize.width * layout.scale, alignment: .topLeading)
            // A worksheet is written on the whole sheet, however short the
            // text is. A page to read is only as tall as the text on it, so
            // that a short text is not a few characters on a blank page.
            .frame(
                minHeight: display.showsGrid ? layout.paperSize.height * layout.scale : 0,
                alignment: .topLeading
            )
            .clipShape(sheet)
            .background {
                // The shadow belongs to the sheet itself, so that it is the
                // sheet that casts it and not the text written on it.
                sheet
                    .fill(WorksheetTheme.paper)
                    .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
            }
    }

    /// The text of the page, with the margins of the sheet around it.
    private var text: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !page.title.isEmpty {
                PageHeading(title: page.title, layout: layout)
            }

            if display.showsGrid {
                WorksheetView(
                    worksheet: page.worksheet,
                    layout: layout,
                    showsPinyin: display.showsPinyin,
                    showsToneColors: display.showsToneColors
                )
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
        // A page with no heading of its own still starts below the margin.
        .padding(.top, page.title.isEmpty ? layout.margin * layout.scale : 0)
    }

    /// The shape of the sheet: the corners of a sheet of paper.
    private var sheet: RoundedRectangle {
        RoundedRectangle(
            cornerRadius: WorksheetPagesView.sheetCornerRadius,
            style: .continuous
        )
    }

    /// The margin that centres the reading column on the page.
    private var side: CGFloat {
        max(0, (layout.paperSize.width * layout.scale - layout.readingColumnWidth) / 2)
    }
}

/// The heading of a page: the chapter it holds.
struct PageHeading: View {
    let title: String
    let layout: WorksheetLayout

    var body: some View {
        Text(title)
            .font(.system(size: layout.headingFontSize * layout.scale, weight: .semibold))
            .foregroundStyle(WorksheetTheme.character.opacity(0.8))
            // The heading is a box of the height the layout counts on, so
            // that the rows under it start where the layout says they do.
            .frame(height: layout.headingLineHeight * layout.scale, alignment: .leading)
            // The heading starts where the first square of the grid starts.
            .padding(.leading, layout.margin * layout.scale)
            .padding(.top, layout.margin * layout.scale)
            .padding(.bottom, layout.headingGap * layout.scale)
    }
}

/// Whether a sheet that size has to be panned in a room that size.
///
/// A page zoomed bigger than the window cannot be seen whole: it is moved
/// around in a scroll of its own, and the edges of it are not cut off.
public struct WorksheetPanning {
    /// Whether the sheet is wider or taller than the room it is drawn in.
    public static func isNeeded(sheet: CGSize, in room: CGSize) -> Bool {
        sheet.width > room.width || sheet.height > room.height
    }
}

/// What the canvas says when there is nothing to write out.
///
/// The canvas is only empty in three ways, and each has its own words: the
/// field is empty, the text in it has no Chinese in it, or the text is
/// Chinese that Hanzi has no reading for. Saying "No text yet" of a reader
/// who has just typed something would be wrong.
public struct WorksheetEmptyState: Sendable, Equatable {
    /// The line the canvas shows.
    public let title: String
    /// What the reader can do about it.
    public let message: String

    /// What the reader can do when there is nothing in the field to read.
    private static let hint = "Type or paste some Chinese, read a picture, or choose a text from the library."

    public init(text: String) {
        if text.isEmpty {
            title = "No text yet"
            message = Self.hint
        } else if text.contains(where: \.isChinese) {
            // Nothing was written out although the text is Chinese: every
            // character in it is one the pinyin table has no reading for.
            title = "Nothing to write out"
            message = "Hanzi has no reading for the characters in this text."
        } else {
            title = "No Chinese characters"
            message = Self.hint
        }
    }
}

/// What to show when there is no worksheet yet.
private struct WorksheetEmptyView: View {
    let state: WorksheetEmptyState

    var body: some View {
        ContentUnavailableView {
            Label(state.title, systemImage: "character.book.closed")
        } description: {
            Text(state.message)
        }
    }
}
