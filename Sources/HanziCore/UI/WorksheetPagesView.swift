import SwiftUI

/// The pages of the text being written out.
///
/// Every page is a sheet of paper: as wide and as tall as the paper the
/// reader has chosen, and drawn smaller when the window is smaller than the
/// paper. The sheet floats over the canvas with room around it. In continuous
/// mode every page is in one long scroll, with a short line between them. In
/// paged mode one page is shown at a time, whole: the reader turns the pages
/// with the arrow keys on the Mac, with a swipe on the phone, or with the bar
/// under the page on either.
public struct WorksheetPagesView: View {
    /// The model the pages come from.
    @Bindable var session: WorksheetSession
    /// The text size the reader has chosen for the system.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The room between the sheet of paper and the edge of a wide canvas.
    public static let canvasPadding: CGFloat = 40
    /// The room between the sheet of paper and the edge of a narrow canvas.
    ///
    /// A phone has little to spare: 40 pt of canvas on each side would take
    /// a fifth of the width of the screen.
    public static let narrowCanvasPadding: CGFloat = 16
    /// The height of the bar that turns the pages.
    public static let pageBarHeight: CGFloat = 40
    /// The corner of the sheet of paper.
    public static let sheetCornerRadius: CGFloat = 5
    /// The name of the space the sheets are measured in: its top is the top
    /// of the canvas, so a sheet that has scrolled past it is above zero.
    static let canvasSpace = "hanzi.canvas"

    public init(session: WorksheetSession) {
        self.session = session
    }

    public var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                content(in: proxy.size)

                // The bar is under the page, in a room of its own, so that
                // it never lies over the sheet it is turning.
                if showsPageBar {
                    PageTurnBar(session: session)
                }
            }
            .coordinateSpace(name: Self.canvasSpace)
            // The session is told what a fitted page was drawn at, so
            // that a step up from fit starts from the page the reader
            // is looking at.
            .onChange(of: fittedScale(in: proxy.size), initial: true) { _, scale in
                session.fittedScale = scale
            }
        }
        .background(WorksheetTheme.canvas)
    }

    /// Whether the bar that turns the pages is shown.
    ///
    /// A text of one page has nowhere else to be, and a bar that says so
    /// would only take room from the page.
    private var showsPageBar: Bool {
        session.pages.count > 1
    }

    /// The scale a page is drawn at when the reader has chosen no zoom.
    private func fittedScale(in size: CGSize) -> CGFloat {
        WorksheetFitting.scale(
            layout: session.layout,
            room: room(in: size),
            canvas: size,
            sheetHeight: sheetHeight,
            showsGrid: session.settings.showsGrid,
            fitsHeight: session.navigation == .paged,
            typeScale: WorksheetTypeScale.multiplier(for: typeSize)
        )
    }

    /// The pages, or the reason there are none.
    @ViewBuilder
    private func content(in size: CGSize) -> some View {
        if session.pages.contains(where: { !$0.worksheet.isEmpty }) {
            // A zoom the reader chose is the size of the page against the
            // paper; a page they left to fit is drawn at what the canvas
            // fitted, with the reading size of the screen taken into
            // account.
            let layout = session.layout.drawn(at: session.settings.zoom ?? fittedScale(in: size))
            let display = PageDisplay(session.settings)

            switch session.navigation {
            case .continuous:
                ContinuousPagesView(
                    session: session,
                    layout: layout,
                    display: display,
                    room: room(in: size),
                    padding: padding(for: size)
                )
            case .paged:
                PagedPagesView(
                    session: session,
                    layout: layout,
                    display: display,
                    room: room(in: size),
                    padding: padding(for: size),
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
        let padding = padding(for: size)
        return CGSize(
            width: max(1, size.width - padding * 2),
            height: max(1, size.height - padding * 2 - (showsPageBar ? Self.pageBarHeight : 0))
        )
    }

    /// The room between the sheet and the edge of the canvas.
    private func padding(for size: CGSize) -> CGFloat {
        size.width >= 600 ? Self.canvasPadding : Self.narrowCanvasPadding
    }
}

/// Every page, in one long scroll, with a short line between them.
private struct ContinuousPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay
    /// The room a sheet has on the canvas.
    let room: CGSize
    /// The room between the sheet and the edge of the canvas.
    let padding: CGFloat

    /// The frames of the sheets that have been laid out, in the space of the
    /// canvas.
    @State private var frames: [Int: CGRect] = [:]
    /// Whether the canvas is being laid out again, and the place it is at is
    /// not the place the reader is at.
    @State private var isHoldingItsPlace = false

    var body: some View {
        ScrollViewReader { proxy in
            // Both ways: a page zoomed wider than the window is panned across,
            // and not cut off at both edges.
            ScrollView([.vertical, .horizontal]) {
                // The pages are built as they come into view: a text with
                // eighty-one chapters does not draw all of them at once.
                LazyVStack(spacing: 0) {
                    ForEach(session.pages) { page in
                        cell(of: page)
                            .id(page.id)
                    }
                }
                // The pages are centred when they are narrower than the window,
                // and start where the window starts when they are wider.
                .frame(minWidth: room.width, alignment: .center)
                // A sheet that reaches the edges of the canvas has no room to
                // spare at its sides: the room is kept above and below it.
                .padding(.horizontal, sheetWidth >= room.width ? 0 : padding)
            }
            // A page the reader turns to is shown from its top. The canvas is
            // asked whenever a page is turned to, and when it has just been
            // made: the scroll of a canvas that was not there a moment ago
            // is nowhere in particular.
            .task(id: session.scrollRequest) {
                // The sheets are laid out before the scroll is asked for.
                await Task.yield()
                let target = session.scrollTarget
                let anchor = WorksheetScrollAnchor.anchor(
                    sheetWidth: sheetWidth,
                    canvasWidth: room.width + padding * 2
                )
                // The scroll of sheets that are laid out as they come into
                // view is an estimate until the sheets around the page have
                // been drawn, and it can land pages away. The page is asked
                // for again until its sheet is the one at the top.
                for _ in 0..<5 {
                    proxy.scrollTo(target, anchor: anchor)
                    try? await Task.sleep(for: .milliseconds(60))
                    if WorksheetPageTops.pageAtTop(frames) == target { break }
                }
            }
            // The page at the top of the scroll is the page being read: the
            // window is named after it, and it is the page that is printed.
            .onPreferenceChange(PageFramesKey.self) { newFrames in
                frames = newFrames
                // While the canvas is laid out again it may be anywhere, and
                // where it is says nothing about where the reader is.
                guard !isHoldingItsPlace else { return }
                if let page = WorksheetPageTops.pageAtTop(newFrames) {
                    session.follow(page)
                }
            }
            .onChange(of: room) { _, _ in
                holdThePageBeingRead()
            }
        }
    }

    /// Asks for the page the reader was on until the canvas has settled.
    ///
    /// The canvas of the phone and the tablet is given another size when a
    /// message appears in the bar under it, and the scroll of the sheets may
    /// then land somewhere else entirely: on the tablet a message took the
    /// reader from page 150 to page 76. While the canvas is laid out again
    /// the page it reports is not followed, and the page the reader was on
    /// is asked for until the sheets have settled.
    ///
    /// The canvas of the Mac keeps its place when the banner under the page
    /// appears, and is not held.
    private func holdThePageBeingRead() {
        #if canImport(UIKit)
        guard !isHoldingItsPlace else { return }
        let page = session.index
        isHoldingItsPlace = true
        Task { @MainActor in
            for wait in [50, 150, 300, 500, 800] {
                try? await Task.sleep(for: .milliseconds(wait))
                session.go(to: page)
            }
            isHoldingItsPlace = false
        }
        #endif
    }

    /// One page, with the room above it that belongs to it.
    ///
    /// The room is part of the page, so that turning to a page shows it with
    /// that room above it and not flush against the edge of the canvas.
    @ViewBuilder
    private func cell(of page: WorksheetPage) -> some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: padding)

            WorksheetPageView(page: page, layout: layout, display: display)
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: PageFramesKey.self,
                            value: [page.id: proxy.frame(in: .named(WorksheetPagesView.canvasSpace))]
                        )
                    }
                }

            if page.id < session.pages.count - 1 {
                // A short rule, not one that runs the width of the window.
                Rectangle()
                    .fill(Color.secondary.opacity(0.18))
                    .frame(width: 160, height: 1)
                    .padding(.vertical, 22)
            } else {
                Color.clear.frame(height: padding)
            }
        }
    }

    /// How wide the sheet is drawn.
    private var sheetWidth: CGFloat {
        layout.paperSize.width * layout.scale
    }
}

/// Where the sheets are, in the space of the canvas.
struct PageFramesKey: PreferenceKey {
    static var defaultValue: [Int: CGRect] { [:] }

    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

/// Where in the canvas a page the reader turns to is put.
public enum WorksheetScrollAnchor {
    /// The point of the page that is put at the same point of the canvas.
    ///
    /// A page that fits the canvas is centred, as it always was. A page
    /// wider than the canvas is put at its leading edge: a page centred in
    /// a canvas too narrow for it is cut off at both edges, and the first
    /// character of every line is out of sight. That is what a page the
    /// reader has zoomed is, and what a page drawn larger for a reader who
    /// has asked the system for larger text is.
    public static func anchor(sheetWidth: CGFloat, canvasWidth: CGFloat) -> UnitPoint {
        sheetWidth > canvasWidth ? UnitPoint(x: 0, y: 0) : UnitPoint(x: 0.5, y: 0)
    }
}

/// Which page is at the top of the canvas.
public enum WorksheetPageTops {
    /// The page being read, of the sheets the canvas has laid out.
    ///
    /// The frames are in the space of the canvas, whose top is zero. The page
    /// whose sheet the top of the canvas is inside is the page being read.
    /// When the top is in the room between two sheets, the sheet below it is
    /// the one being read: it is the one the reader can see.
    public static func pageAtTop(_ frames: [Int: CGRect]) -> Int? {
        let onScreen = frames.filter { $0.value.maxY > 0 }
        let holdingTheTop = onScreen.filter { $0.value.minY <= 0 }
        if let page = holdingTheTop.max(by: { $0.value.minY < $1.value.minY }) {
            return page.key
        }
        return onScreen.min(by: { $0.value.minY < $1.value.minY })?.key
    }
}

/// One page at a time, whole.
private struct PagedPagesView: View {
    @Bindable var session: WorksheetSession
    let layout: WorksheetLayout
    let display: PageDisplay
    /// The room the sheet has on the canvas.
    let room: CGSize
    /// The room between the sheet and the edge of the canvas.
    let padding: CGFloat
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
    /// is turned to with the bar under it, or fitted to the screen again
    /// and swiped.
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
            .padding(.horizontal, sheet.width >= room.width ? 0 : padding)
            .padding(.vertical, padding)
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
            .padding(padding)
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

/// The bar that turns the pages: where the reader is in the text, and the
/// two buttons that move through it.
///
/// The bar is there in both ways of showing the pages, so that a page can
/// always be turned without a gesture: a swipe is not the only way to turn
/// one, and a page that has been zoomed bigger than the screen is moved
/// around in a scroll of its own that would otherwise take every drag.
struct PageTurnBar: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        HStack {
            Button {
                session.turnToPreviousPage()
            } label: {
                Label("Previous page", systemImage: "chevron.left")
            }
            .labelStyle(.iconOnly)
            .disabled(session.index == 0)

            Spacer()

            Text(session.pagePosition)
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                session.turnToNextPage()
            } label: {
                Label("Next page", systemImage: "chevron.right")
            }
            .labelStyle(.iconOnly)
            .disabled(session.index >= session.pages.count - 1)
        }
        .padding(.horizontal, 16)
        .frame(height: WorksheetPagesView.pageBarHeight)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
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

/// How much larger a page is drawn for a reader who has chosen a larger
/// text size.
///
/// The page is the printed page, whose sizes are the paper's and do not
/// follow the system. A reader who has asked the system for larger text is
/// asking for larger text on the screen: the page is drawn larger, and is
/// moved around in the window when it no longer fits. What comes out of the
/// printer is not touched.
public enum WorksheetTypeScale {
    /// How much larger than the fitted page a page is drawn.
    public static func multiplier(for size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall, .small, .medium, .large:
            return 1
        case .accessibility1:
            return 1.25
        case .accessibility2:
            return 1.4
        case .accessibility3:
            return 1.6
        case .accessibility4:
            return 1.8
        case .accessibility5:
            return 2
        default:
            // The sizes between large and the accessibility sizes belong to
            // the phone: they are a little larger, not a lot.
            return size > .large ? 1.1 : 1
        }
    }
}

/// How large a page is drawn when the reader has chosen no zoom.
///
/// A page is fitted to the window, so that the whole of it is seen. A page
/// of reading text is then raised until its pinyin can be read: on a phone
/// the whole page fits at a size that makes the pinyin under each character
/// a little under 9 pt, which is too small to be the point of the app. The
/// sheet may reach the edges of the canvas to get there, and no further.
public enum WorksheetFitting {
    /// The least the pinyin of the reading column is drawn at on a screen.
    public static let smallestReadingPinyin: CGFloat = 11

    /// The scale a page is drawn at in a room.
    ///
    /// - Parameters:
    ///   - layout: the layout of the page on the paper.
    ///   - room: the room the sheet has on the canvas.
    ///   - canvas: the canvas itself, which the sheet may reach the edges of.
    ///   - sheetHeight: how tall the sheet is on the paper.
    ///   - showsGrid: whether the page is a worksheet of squares. A
    ///     worksheet is fitted whole: its squares are written in.
    ///   - fitsHeight: whether the sheet is fitted to the height of the
    ///     window as well as to its width, as one page at a time is.
    ///   - typeScale: how much larger the reader's text size draws the page.
    public static func scale(
        layout: WorksheetLayout,
        room: CGSize,
        canvas: CGSize,
        sheetHeight: CGFloat,
        showsGrid: Bool,
        fitsHeight: Bool,
        typeScale: CGFloat
    ) -> CGFloat {
        let fitted = fitsHeight
            ? layout.scaled(toFit: room, contentHeight: sheetHeight).scale
            : layout.scaled(toFit: room.width).scale

        var scale = fitted
        if !showsGrid {
            let legible = Self.smallestReadingPinyin / layout.onPaper.readingPinyinFontSize
            let canvasAllows = min(1, canvas.width / layout.paperSize.width)
            scale = max(fitted, min(legible, canvasAllows))
            // A page to read is drawn larger for a reader who has asked the
            // system for larger text. A worksheet is not: its squares are
            // written in, and the whole sheet is seen.
            scale *= typeScale
        }
        return scale
    }
}

/// The platform the canvas is drawn on.
public enum WorksheetPlatform: Sendable, Equatable {
    case mac
    case ios

    /// The platform this code is running on.
    public static var current: WorksheetPlatform {
        #if os(macOS)
        .mac
        #else
        .ios
        #endif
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

    public init(text: String, platform: WorksheetPlatform = .current) {
        if text.isEmpty {
            title = "No text yet"
            message = Self.hint(platform)
        } else if text.contains(where: \.isChinese) {
            // Nothing was written out although the text is Chinese: every
            // character in it is one the pinyin table has no reading for.
            title = "Nothing to write out"
            message = "Hanzi has no reading for the characters in this text."
        } else {
            title = "No Chinese characters"
            message = Self.hint(platform)
        }
    }

    /// What the reader can do, in the words of the controls they can see.
    ///
    /// A hint that names a control that is not on the screen is a hint that
    /// cannot be followed, so each platform is told about its own.
    private static func hint(_ platform: WorksheetPlatform) -> String {
        let what = "Hanzi writes the pinyin under each character, and can lay the text out as a worksheet of squares to print."
        switch platform {
        case .mac:
            return "Type or paste Chinese in the field at the top of the window, choose a text from the Texts menu, or use Open a file… to read a PDF, a picture or a text file. \(what)"
        case .ios:
            return "Type or paste Chinese in the field at the bottom of the screen, tap Texts to choose a text, or tap the photo button to read a picture. \(what)"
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
