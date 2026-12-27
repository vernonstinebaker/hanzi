import SwiftUI

/// The measurements of the canvas the sheets of paper are drawn on.
///
/// They are here, and not in the view, because a generic view cannot hold a
/// stored property that is the same for every one of its types.
public enum WorksheetCanvas {
    /// The room between the sheet of paper and the edge of a wide canvas.
    public static let canvasPadding: CGFloat = 40
    /// The room between the sheet of paper and the edge of a narrow canvas.
    ///
    /// A phone has little to spare: 40 pt of canvas on each side would take
    /// a fifth of the width of the screen.
    public static let narrowCanvasPadding: CGFloat = 16
    /// The least height of the bar that turns the pages.
    ///
    /// It is as tall as the least a target may be, so that the two buttons
    /// of the bar can be hit in a square of 44 pt.
    public static let pageBarHeight: CGFloat = 44
    /// The corner of the sheet of paper.
    public static let sheetCornerRadius: CGFloat = 5
    /// The name of the space the sheets are measured in: its top is the top
    /// of the canvas, so a sheet that has scrolled past it is above zero.
    static let canvasSpace = "hanzi.canvas"
}

/// The pages of the text being written out.
///
/// Every page is a sheet of paper: as wide and as tall as the paper the
/// reader has chosen, and drawn smaller when the window is smaller than the
/// paper. The sheet floats over the canvas with room around it. In continuous
/// mode every page is in one long scroll, with a short line between them. In
/// paged mode one page is shown at a time, whole: the reader turns the pages
/// with the arrow keys on the Mac, with a swipe on the phone, or with the bar
/// under the page on either.
///
/// When there is nothing to write out, the canvas says why, and offers what
/// can be done about it: the actions the app passes in.
public struct WorksheetPagesView<Actions: View>: View {
    /// The model the pages come from.
    @Bindable var session: WorksheetSession
    /// The text size the reader has chosen for the system.
    @Environment(\.dynamicTypeSize) private var typeSize
    /// What the canvas offers to do about having nothing on it.
    private let actions: Actions

    public init(session: WorksheetSession, @ViewBuilder actions: () -> Actions) {
        self.session = session
        self.actions = actions()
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
            .coordinateSpace(.named(WorksheetCanvas.canvasSpace))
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
                    padding: padding(for: size)
                )
            }
        } else {
            WorksheetEmptyView(state: WorksheetEmptyState(text: session.text), actions: actions)
        }
    }

    /// The room a sheet has on a canvas of that size.
    private func room(in size: CGSize) -> CGSize {
        let padding = padding(for: size)
        return CGSize(
            width: max(1, size.width - padding * 2),
            height: max(
                1,
                size.height - padding * 2 - (showsPageBar ? WorksheetTypeScale.barHeight(for: typeSize) : 0)
            )
        )
    }

    /// The room between the sheet and the edge of the canvas.
    private func padding(for size: CGSize) -> CGFloat {
        size.width >= 600 ? WorksheetCanvas.canvasPadding : WorksheetCanvas.narrowCanvasPadding
    }
}

public extension WorksheetPagesView where Actions == EmptyView {
    /// The pages of a text, with nothing offered on an empty canvas.
    init(session: WorksheetSession) {
        self.init(session: session) { EmptyView() }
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

    /// What the canvas knows about itself: the sheets it has laid out, the
    /// page it has been asked to show, and the wait that follows the page at
    /// its top. None of it is state of the view: a view that is told
    /// something about itself lays itself out again, and a canvas that is
    /// laid out again while it is being laid out can be left pages away from
    /// where it was.
    @State private var ledger = WorksheetCanvasLedger()

    /// The pages whose sheets are drawn: the sheets around the place the
    /// canvas is at. A page that is not drawn keeps its place, so the canvas
    /// is as tall as the text.
    @State private var drawn: ClosedRange<Int> = 0...0

    var body: some View {
        let space = WorksheetCanvas.canvasSpace
        // Where the sheets of the canvas are is worked out once each time
        // the canvas is laid out, and not again for every sheet that is
        // drawn: a text of a hundred and fifty pages would otherwise be
        // measured a hundred and fifty times over.
        let stack = WorksheetSheetStack(pages: session.pages, layout: layout, padding: padding)
        return ScrollViewReader { proxy in
            // Both ways: a page zoomed wider than the window is panned across,
            // and not cut off at both edges.
            ScrollView([.vertical, .horizontal]) {
                // Every page has a place of a known height, and the sheets
                // around the place the canvas is at are the ones that are
                // drawn: a text with eighty-one chapters does not draw all of
                // them at once, and a sheet that is not drawn still has a
                // place the canvas can be scrolled to.
                VStack(spacing: 0) {
                    ForEach(session.pages) { page in
                        cell(of: page, stack: stack)
                            .id("hanzi.page.\(page.id)")
                    }
                }
                // The pages are centred when they are narrower than the window,
                // and start where the window starts when they are wider.
                .frame(minWidth: room.width, alignment: .center)
                // A sheet that reaches the edges of the canvas has no room to
                // spare at its sides: the room is kept above and below it.
                .padding(.horizontal, sheetWidth >= room.width ? 0 : padding)
                // Where the canvas is in the text, which is what the sheets
                // that are drawn are chosen by.
                .onGeometryChange(for: CGRect.self) { content in
                    content.frame(in: .named(space))
                } action: { frame in
                    let pages = stack.drawnPages(at: -frame.minY, room: room)
                    if pages != drawn { drawn = pages }
                }
            }
            // A text that has just been chosen or typed is a canvas that has
            // just been made: its scroll is nowhere in particular, and a
            // canvas that is asked to show a page while its sheets are still
            // being laid out can be left hundreds of points from the page.
            // A canvas that is made again starts at the top of the text,
            // which is the page a new text is read from.
            .id(session.textGeneration)
            // A page the reader turns to is shown from its top. The canvas is
            // asked whenever a page is turned to, when it has just been made,
            // and whenever its sheets are laid out another way: the scroll of
            // a canvas that was not there a moment ago is nowhere in
            // particular.
            .task(id: session.scrollRequest) {
                let request = session.scrollRequest
                let target = session.scrollTarget
                var current = WorksheetScrollAsk(target: target)
                ledger.ask = current
                // The canvas is not scrolled to begin with. A canvas that has
                // just been made starts at the top of the text, which is the
                // page a new text is read from, and scrolling it to a page
                // it already shows moved it seven pages away on the tablet.
                // The scroll of sheets that are laid out as they come into
                // view is an estimate until the sheets around the page have
                // been drawn, and it can land pages away. So the canvas is
                // scrolled only when it does not show the page, and the page
                // is asked for again until its sheet is the one at the top,
                // and stays there.
                for wait in Self.askWaits {
                    try? await Task.sleep(for: .milliseconds(wait))
                    guard !Task.isCancelled, session.scrollRequest == request else { return }
                    let showsThePage = isShown(target)
                    if WorksheetScrollAsk.shouldScroll(showsThePage: showsThePage) {
                        proxy.scrollTo("hanzi.page.\(target)", anchor: anchor)
                    }
                    _ = current.laidOut(showsThePage: showsThePage)
                    ledger.ask = current.isSettled ? nil : current
                    if current.isSettled { return }
                }
                // The canvas has had its time to show the page: what it
                // reports is the place the reader is at again.
                ledger.ask = nil
                followWhenTheCanvasHasSettled()
            }
            .onDisappear {
                ledger.following?.cancel()
            }
            // The canvas is given another size when a message takes room
            // from the page, when the window is resized, and when the
            // inspector is opened: its sheets are laid out again, and the
            // page the reader was on is asked for again.
            .onChange(of: room) { _, _ in
                session.go(to: session.index)
            }
        }
    }

    /// Follows the page at the top of the canvas once it has stopped moving.
    ///
    /// The sheets of a canvas that is being laid out again are reported
    /// while they are still moving, and a page reported then says nothing
    /// about where the reader is: on the tablet a message that took another
    /// line took the reader from page 150 to page 148. So a page is
    /// followed when the frames have not changed for a moment.
    private func followWhenTheCanvasHasSettled() {
        ledger.following?.cancel()
        ledger.following = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            // A canvas that has been asked to show a page and does not show
            // it is somewhere its sheets were laid out, and not somewhere
            // the reader is: what it reports is not followed.
            guard !Task.isCancelled, ledger.ask == nil,
                  let page = WorksheetPageTops.pageAtTop(
                      ledger.frames(of: session.textGeneration),
                      lastPage: session.pages.count - 1,
                      viewportHeight: room.height + padding * 2
                  ) else { return }
            session.follow(page)
        }
    }

    /// Whether the canvas shows a page the way it was asked to.
    private func isShown(_ page: Int) -> Bool {
        WorksheetPageTops.isShown(
            page,
            in: ledger.frames(of: session.textGeneration),
            room: padding,
            lastPage: session.pages.count - 1,
            viewportHeight: room.height + padding * 2
        )
    }

    /// Where in the canvas a page the reader turns to is put.
    private var anchor: UnitPoint {
        WorksheetScrollAnchor.anchor(
            sheetWidth: sheetWidth,
            canvasWidth: room.width + padding * 2
        )
    }

    /// How long the canvas is given to show a page before it is looked at
    /// again: a moment, and then longer, for as long as a canvas of a
    /// hundred and fifty-one sheets takes to lay out.
    private static let askWaits = [60, 140, 300, 500, 1000, 1500]

    /// One page, with the room above it that belongs to it.
    ///
    /// The room is part of the page, so that turning to a page shows it with
    /// that room above it and not flush against the edge of the canvas.
    private func cell(of page: WorksheetPage, stack: WorksheetSheetStack) -> some View {
        // The canvas this sheet is laid out on, which is the canvas it leaves
        // when it goes: a canvas that is made again takes the place of the
        // one before it, and the sheets of the canvas before it can go after
        // the sheets of the new one have been laid out.
        let canvas = session.textGeneration
        let space = WorksheetCanvas.canvasSpace
        return VStack(spacing: 0) {
            Color.clear.frame(height: padding)

            if drawn.contains(page.id) {
                WorksheetPageView(page: page, layout: layout, display: display)
                    // The canvas is told how tall the sheet is instead of
                    // measuring it: a sheet that is measured is measured one
                    // way while the canvas is estimating and another way when
                    // it is drawn, and the sheets of a text to read were laid
                    // out over one another.
                    .frame(height: stack.sheetHeight(of: page), alignment: .top)
                    // Where the sheet is, and when it is gone: the frames of
                    // a canvas are the frames of the sheets that are laid out
                    // now.
                    .onGeometryChange(for: CGRect.self) { proxy in
                        proxy.frame(in: .named(space))
                    } action: { frame in
                        ledger.laidOut(page.id, on: canvas, frame: frame)
                        followWhenTheCanvasHasSettled()
                    }
                    .onDisappear {
                        ledger.gone(page.id, of: canvas, stillDrawn: drawn.contains(page.id))
                    }
            } else {
                // The place of a sheet that is not drawn is kept.
                Color.clear.frame(height: stack.sheetHeight(of: page))
            }

            if page.id < session.pages.count - 1 {
                // A short rule, not one that runs the width of the window.
                Rectangle()
                    .fill(Color.secondary.opacity(0.18))
                    .frame(width: 160, height: 1)
                    .padding(.vertical, (WorksheetSheetStack.ruleHeight - 1) / 2)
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
    ///
    /// At the end of the text the canvas has scrolled as far as it can: the
    /// last sheet cannot be put at the top of a canvas that has no text
    /// under it, and the sheet that holds the top edge is there only because
    /// the text ran out. The page being read is then the last page, so that
    /// turning to the last page of a text stays on the last page.
    ///
    /// - Parameters:
    ///   - frames: where the sheets the canvas has laid out are.
    ///   - lastPage: the last page of the text.
    ///   - viewportHeight: how tall the canvas is.
    public static func pageAtTop(
        _ frames: [Int: CGRect],
        lastPage: Int,
        viewportHeight: CGFloat
    ) -> Int? {
        let onScreen = frames.filter { $0.value.maxY > 0 }
        let holdingTheTop = onScreen.filter { $0.value.minY <= 0 }
        if let page = holdingTheTop.max(by: { $0.value.minY < $1.value.minY }) {
            if hasRunOut(frames, lastPage: lastPage, viewportHeight: viewportHeight) {
                return lastPage
            }
            return page.key
        }
        return onScreen.min(by: { $0.value.minY < $1.value.minY })?.key
    }

    /// Whether the canvas shows a page the way it was asked to: from its top,
    /// with the room above it that belongs to it.
    ///
    /// A canvas with no text left under its last sheet cannot put that sheet
    /// at its top. The page is shown as far as the text goes when the canvas
    /// has run out of text and the page is in sight.
    ///
    /// - Parameters:
    ///   - page: the page the canvas was asked to show.
    ///   - frames: where the sheets the canvas has laid out are.
    ///   - room: the room there is above a sheet shown from its top.
    ///   - lastPage: the last page of the text.
    ///   - viewportHeight: how tall the canvas is.
    public static func isShown(
        _ page: Int,
        in frames: [Int: CGRect],
        room: CGFloat,
        lastPage: Int,
        viewportHeight: CGFloat
    ) -> Bool {
        guard let frame = frames[page] else { return false }
        if abs(frame.minY - room) <= tolerance { return true }
        return hasRunOut(frames, lastPage: lastPage, viewportHeight: viewportHeight)
            && frame.maxY > 0
            && frame.minY < viewportHeight
    }

    /// How far from where it was asked for a sheet may be and still count as
    /// shown from its top.
    ///
    /// A scroll lands on whole points, and a sheet can be laid out a fraction
    /// of a point from the place it was asked for.
    static let tolerance: CGFloat = 1

    /// Whether the canvas has scrolled as far as it can: the last sheet is
    /// whole and in sight, and there is no text below it.
    ///
    /// The room under the last sheet is not asked for. A canvas does not
    /// always scroll to the very end of that room, and the room the app
    /// computes is not always the room that is drawn: on the tablet the
    /// canvas stopped with five points of canvas under the last sheet, and
    /// the text had run out all the same. What is left to scroll is at most
    /// that room, which is empty.
    private static func hasRunOut(
        _ frames: [Int: CGRect],
        lastPage: Int,
        viewportHeight: CGFloat
    ) -> Bool {
        guard let last = frames[lastPage], last.maxY > 0 else { return false }
        return last.maxY <= viewportHeight + tolerance
    }
}

/// The canvas being asked to show a page until it shows it.
///
/// The sheets of a canvas are laid out as they come into view, and laid out
/// again whenever the reader zooms, shows the pages another way, or a
/// message takes room from the page. The scroll of a canvas that has just
/// been laid out is an estimate, and the page asked for can be pages away
/// from the page shown: a text that was just chosen was shown from page 72
/// of 151, and the frames said for a moment that the first page was at the
/// top. So an ask is not one scroll. The canvas is asked again each time it
/// is looked at, until the page asked for has been shown from its top twice
/// running.
public struct WorksheetScrollAsk: Equatable, Sendable {
    /// The page the canvas was asked to show.
    public let target: Int
    /// How many times running the canvas has shown the page asked for.
    public private(set) var shown = 0

    public init(target: Int) {
        self.target = target
    }

    /// Tells the ask whether the canvas shows the page it was asked for
    /// now that its sheets have been laid out, and says whether the canvas
    /// is asked again.
    public mutating func laidOut(showsThePage: Bool) -> Bool {
        shown = showsThePage ? shown + 1 : 0
        return !isSettled
    }

    /// Whether the canvas has shown the page asked for long enough for the
    /// ask to be over.
    public var isSettled: Bool {
        shown >= Self.confirmations
    }

    /// How many times running the page asked for has to be at the top of
    /// the canvas for the ask to be over.
    static let confirmations = 2

    /// Whether the canvas is scrolled to the page it was asked for, now that
    /// its sheets have been laid out.
    public static func shouldScroll(showsThePage: Bool) -> Bool {
        !showsThePage
    }
}

/// What the canvas knows about itself.
///
/// The sheets of a canvas are built as they come into view, so the frames
/// are those of the sheets that are laid out now. A sheet that has gone is
/// not on the canvas any more, and its frame is not kept: a text that was
/// just chosen was reported as showing page 8 of 151, because the frames of
/// sheets that had been laid out for a moment were still there.
///
/// None of this is state of a view. A view that is told something about
/// itself lays itself out again, and a canvas that is laid out again while
/// it is being laid out can be left pages away from where it was: on the
/// tablet the canvas of a text that had just been chosen was moved seven
/// pages away, and only because its frames had been written down.
public final class WorksheetCanvasLedger {
    /// Where the sheets are, in the space of the canvas, and the canvas each
    /// of them was laid out on.
    private var sheets: [Int: (canvas: Int, frame: CGRect)] = [:]
    /// The page the canvas has been asked to show and has not settled on.
    public var ask: WorksheetScrollAsk?
    /// The wait that follows the page at the top of the canvas once the
    /// canvas has stopped moving.
    public var following: Task<Void, Never>?

    public init() {}

    /// Where the sheets of a canvas are, in the space of the canvas.
    public func frames(of canvas: Int) -> [Int: CGRect] {
        sheets.compactMapValues { $0.canvas == canvas ? $0.frame : nil }
    }

    /// Tells the ledger where a sheet of a canvas is.
    ///
    /// A canvas that is made again takes the place of the one before it:
    /// what an earlier canvas laid out is not on the canvas any more.
    public func laidOut(_ page: Int, on canvas: Int, frame: CGRect) {
        for other in sheets.filter({ $0.value.canvas < canvas }).keys {
            sheets[other] = nil
        }
        sheets[page] = (canvas, frame)
    }

    /// Tells the ledger that a sheet of a canvas has gone.
    ///
    /// The sheets of a canvas that has been replaced can go after the sheets
    /// of the canvas that replaced it have been laid out: a sheet that has
    /// gone is only the sheet of the canvas it was laid out on.
    ///
    /// A sheet whose page is still drawn is a sheet that has been laid out
    /// again: a new sheet has taken its place, and the frame in the ledger
    /// is the frame of the sheet that is drawn now. A canvas is laid out
    /// again when a message takes room from it, when the bar that turns the
    /// pages comes, and when the window is resized, and the sheet before can
    /// go after the new one has been laid out. Its frame is kept: with no
    /// frame for the page it was asked to show, a canvas that had just been
    /// made followed the reader to the page after it.
    ///
    /// - Parameters:
    ///   - page: the page of the sheet that has gone.
    ///   - canvas: the canvas the sheet was laid out on.
    ///   - stillDrawn: whether the page is still one of the sheets drawn.
    public func gone(_ page: Int, of canvas: Int, stillDrawn: Bool) {
        guard !stillDrawn else { return }
        guard sheets[page]?.canvas == canvas else { return }
        sheets[page] = nil
    }
}

/// Where the sheets of the canvas are, and how tall each of them is.
///
/// The sheets of a canvas are built as they come into view, so the canvas
/// has to know how tall a sheet it has not built is before it builds it. A
/// height that is measured is measured one way while the canvas is
/// estimating and another way when the sheet is drawn, and the sheets of a
/// text to read were laid out over one another on the tablet: a text of
/// 151 pages was shown from page 8, and a message at the end of the text
/// took the reader from page 151 to page 147. The height of a sheet is
/// known from the layout, so the canvas is told it and does not measure it.
///
/// A canvas that is told the height of every sheet is laid out in full:
/// every page has a place of a known height, and only the sheets around the
/// place the canvas is at are drawn.
public struct WorksheetSheetStack: Sendable, Equatable {
    /// The pages of the text.
    public let pages: [WorksheetPage]
    /// The layout the pages are drawn at.
    public let layout: WorksheetLayout
    /// The room between a sheet and the edge of the canvas.
    public let padding: CGFloat

    /// How tall each sheet is drawn, by the page it belongs to.
    private let heights: [Int: CGFloat]
    /// Where each sheet starts, from the top of the text, by its page.
    private let tops: [Int: CGFloat]
    /// How tall the place of each page is, by its page.
    private let cells: [Int: CGFloat]
    /// How tall the whole text is on the canvas.
    private let total: CGFloat

    public init(
        pages: [WorksheetPage],
        layout: WorksheetLayout,
        padding: CGFloat
    ) {
        self.pages = pages
        self.layout = layout
        self.padding = padding

        var heights: [Int: CGFloat] = [:]
        var tops: [Int: CGFloat] = [:]
        var cells: [Int: CGFloat] = [:]
        var y: CGFloat = 0
        let last = pages.last?.id
        for page in pages {
            // Every sheet is the whole sheet of paper, read or written.
            let height = layout.paperSize.height * layout.scale
            let cell = padding + height + (page.id == last ? padding : Self.ruleHeight)
            heights[page.id] = height
            tops[page.id] = y + padding
            cells[page.id] = cell
            y += cell
        }
        self.heights = heights
        self.tops = tops
        self.cells = cells
        self.total = y
    }

    /// The height of the rule between two sheets: the rule itself, and the
    /// room above and below it.
    public static let ruleHeight: CGFloat = 45

    /// How tall a sheet is drawn.
    public func sheetHeight(of page: WorksheetPage) -> CGFloat {
        heights[page.id] ?? 0
    }

    /// How tall the place of a page on the canvas is: the room above its
    /// sheet, the sheet, and the rule under it. The last page has the room
    /// of the canvas under it instead of a rule.
    public func cellHeight(of page: WorksheetPage) -> CGFloat {
        cells[page.id] ?? 0
    }

    /// Where the sheet of a page starts, from the top of the text.
    public func top(of page: WorksheetPage) -> CGFloat {
        tops[page.id] ?? padding
    }

    /// How tall the whole text is on the canvas.
    public var height: CGFloat { total }

    /// Where the sheets of the canvas are, in the space of the canvas, when
    /// the canvas has been scrolled to a page.
    ///
    /// The canvas is scrolled until the sheet of the page is at its top, as
    /// far as it can scroll: the last sheet of a text cannot be put at the
    /// top of a canvas that has no text under it.
    ///
    /// - Parameters:
    ///   - page: the page the canvas was scrolled to.
    ///   - viewportHeight: how tall the canvas is.
    public func frames(scrolledTo page: Int, viewportHeight: CGFloat) -> [Int: CGRect] {
        guard let target = pages.first(where: { $0.id == page }) ?? pages.first else { return [:] }
        let most = max(0, height - viewportHeight)
        let offset = min(max(0, top(of: target) - padding), most)
        var frames: [Int: CGRect] = [:]
        for other in pages {
            frames[other.id] = CGRect(
                x: 0,
                y: top(of: other) - offset,
                width: layout.paperSize.width * layout.scale,
                height: sheetHeight(of: other)
            )
        }
        return frames
    }

    /// The pages whose sheets are drawn when the canvas is at a place.
    ///
    /// A sheet is drawn from a room above the canvas to two rooms below it:
    /// the sheets the reader can see, and the sheets they are about to see.
    /// The places of the pages that are not drawn are kept, so the canvas
    /// is as tall as the text and a page can be turned to anywhere in it.
    ///
    /// - Parameters:
    ///   - place: how far from the top of the text the canvas is.
    ///   - room: the room a sheet has on the canvas.
    public func drawnPages(at place: CGFloat, room: CGSize) -> ClosedRange<Int> {
        guard let first = pages.first?.id, let last = pages.last?.id else { return 0...0 }
        let above = place - room.height
        let below = place + room.height * 2
        var lower = last
        var upper = first
        var found = false
        for page in pages {
            let top = (tops[page.id] ?? 0) - padding
            let bottom = top + (cells[page.id] ?? 0)
            if bottom >= above, top <= below {
                lower = min(lower, page.id)
                upper = max(upper, page.id)
                found = true
            }
        }
        return found ? lower...upper : first...first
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

    /// The sheet as it is drawn, in the room it is drawn in.
    private var sheet: CGSize { WorksheetPanning.sheet(of: layout) }

    #if canImport(UIKit)
    var body: some View {
        TabView(selection: $session.selectedPage) {
            ForEach(session.pages) { page in
                Tab(value: page.id) { pageView(page) }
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
        // A page zoomed bigger than the window is moved around in a scroll
        // of its own, both ways, as it is on the phone: a page that fits is
        // shown exactly as it was before, so that a swipe still turns it.
        ScrollView(
            WorksheetPanning.isNeeded(sheet: sheet, in: room) ? [.vertical, .horizontal] : .vertical
        ) {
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
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The square a button of the bar can be hit in.
    ///
    /// A chevron is a small mark, and a small mark is a small thing to hit.
    /// The button is as large as the least a target may be, whatever the
    /// size of the chevron drawn in it.
    static let hitTarget: CGFloat = 44

    var body: some View {
        HStack {
            Button {
                turn { session.turnToPreviousPage() }
            } label: {
                Label("Previous page", systemImage: "chevron.left")
                    .labelStyle(.iconOnly)
                    .frame(width: Self.hitTarget, height: Self.hitTarget)
                    .contentShape(Rectangle())
            }
            .disabled(session.index == 0)

            Spacer()

            Text(session.pagePosition)
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                turn { session.turnToNextPage() }
            } label: {
                Label("Next page", systemImage: "chevron.right")
                    .labelStyle(.iconOnly)
                    .frame(width: Self.hitTarget, height: Self.hitTarget)
                    .contentShape(Rectangle())
            }
            .disabled(session.index >= session.pages.count - 1)
        }
        .padding(.horizontal, 16)
        .frame(height: WorksheetTypeScale.barHeight(for: typeSize))
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    /// Turns the page, and says where the reader now is.
    ///
    /// A page that turns without a word is a page that turned to a reader
    /// who is listening: the bar says where they are, out loud.
    private func turn(_ action: () -> Void) {
        action()
        WorksheetAccessibility.announce(session.pagePosition)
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
            // Every page is the whole sheet of paper, however short the text
            // on it is: a page is a sheet of paper, like a page of a
            // notebook, and the room under the text is paper.
            .frame(
                minHeight: layout.paperSize.height * layout.scale,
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
            // The text of a page can be copied, as the text of any document
            // can: a reader who wants the characters somewhere else should
            // not have to type them again.
            .contextMenu {
                Button {
                    WorksheetPasteboard.system.copy(page.worksheet.plainText)
                } label: {
                    Label("Copy Text", systemImage: "doc.on.doc")
                }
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
            cornerRadius: WorksheetCanvas.sheetCornerRadius,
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
            // The heading is a heading to a screen reader, so that a long
            // text can be gone through chapter by chapter.
            .accessibilityAddTraits(.isHeader)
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
    /// The sheet of a layout, as it is drawn: the whole paper at the scale
    /// the page is drawn at.
    ///
    /// Every page is a whole sheet of paper, so the sheet is the paper and
    /// not the text on it.
    public static func sheet(of layout: WorksheetLayout) -> CGSize {
        CGSize(
            width: layout.paperSize.width * layout.scale,
            height: layout.paperSize.height * layout.scale
        )
    }

    /// The most a sheet may be larger than its room and still be taken to
    /// fit in it.
    ///
    /// A page fitted to its room is drawn at a scale worked out by dividing
    /// one size by the other, and multiplying back can leave the sheet a hair
    /// larger than the room. A page that is panned is a page the reader
    /// cannot turn with a swipe, so a hair does not count.
    public static let rounding: CGFloat = 0.5

    /// Whether the sheet is wider or taller than the room it is drawn in.
    public static func isNeeded(sheet: CGSize, in room: CGSize) -> Bool {
        sheet.width > room.width + rounding || sheet.height > room.height + rounding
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

    /// The height of the bar that turns the pages, for a reader who has
    /// chosen that text size.
    ///
    /// The bar is at least 44 pt tall, so that its buttons can be hit in a
    /// square of 44 pt, and it grows with the text of the reader: the place
    /// in the text is written in the bar.
    public static func barHeight(for size: DynamicTypeSize) -> CGFloat {
        max(44, bodyFontSize(for: size) * 1.35 + 12)
    }

    /// The size of the text of the body, as the system draws it at that text
    /// size.
    static func bodyFontSize(for size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall: 14
        case .small: 15
        case .medium: 16
        case .large: 17
        case .xLarge: 19
        case .xxLarge: 21
        case .xxxLarge: 23
        case .accessibility1: 28
        case .accessibility2: 33
        case .accessibility3: 40
        case .accessibility4: 47
        case .accessibility5: 53
        default: 17
        }
    }
}

/// How large a page is drawn when the reader has chosen no zoom.
///
/// A page is fitted to the window, so that the whole of it is seen. A page
/// of reading text that scrolls is then raised until its pinyin can be read:
/// on a phone the page fits at a size that makes the pinyin under each
/// character a little under 9 pt, which is too small to be the point of the
/// app. The sheet may reach the edges of the canvas to get there, and no
/// further. A page that is turned to is not raised: one page at a time is the
/// whole sheet, and the reader zooms when they want it larger.
public enum WorksheetFitting {
    /// The least the pinyin is drawn at on a screen.
    public static let smallestReadingPinyin: CGFloat = 11

    /// The scale a page is drawn at in a room.
    ///
    /// - Parameters:
    ///   - layout: the layout of the page on the paper.
    ///   - room: the room the sheet has on the canvas.
    ///   - canvas: the canvas itself, which the sheet may reach the edges of.
    ///   - showsGrid: whether the page is a worksheet of squares, whose
    ///     pinyin is written under each square.
    ///   - fitsHeight: whether the sheet is fitted to the height of the
    ///     window as well as to its width, as one page at a time is.
    ///   - typeScale: how much larger the reader's text size draws the page.
    public static func scale(
        layout: WorksheetLayout,
        room: CGSize,
        canvas: CGSize,
        showsGrid: Bool,
        fitsHeight: Bool,
        typeScale: CGFloat
    ) -> CGFloat {
        let fitted = fitsHeight
            ? layout.scaled(toFit: room).scale
            : layout.scaled(toFit: room.width).scale

        // A page that is turned to is seen whole, so that a swipe still
        // turns it: one page at a time is the whole sheet, and the reader
        // zooms when they want it larger.
        guard !fitsHeight else { return fitted }

        // A page that scrolls is drawn larger than it fits, so that the
        // pinyin can be read: the pinyin of the reading column, or the
        // pinyin under the squares of a worksheet. The sheet may reach the
        // edges of the canvas to get there, and no further.
        let pinyin = showsGrid
            ? layout.onPaper.pinyinFontSize
            : layout.onPaper.readingPinyinFontSize
        let legible = pinyin > 0 ? Self.smallestReadingPinyin / pinyin : 1
        let canvasAllows = min(1, canvas.width / layout.paperSize.width)

        // A page is drawn larger again for a reader who has asked the system
        // for larger text.
        return max(fitted, min(legible, canvasAllows)) * typeScale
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
            message = "Hanzi has no reading for the characters in this text. " + Self.nextStep(platform)
        } else {
            title = "No Chinese characters"
            message = Self.hint(platform)
        }
    }

    /// What the reader can do about a text Hanzi has no reading for, in the
    /// words of the controls they can see.
    ///
    /// A reader who is told that nothing can be written out is told what to
    /// do next: there is nothing else on the canvas to do.
    private static func nextStep(_ platform: WorksheetPlatform) -> String {
        switch platform {
        case .mac:
            "Type or paste other Chinese in the field at the top of the window, or choose a text from the Texts menu."
        case .ios:
            "Type or paste other Chinese in the field at the bottom of the screen, or tap Texts to choose a text."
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
            return "Type or paste Chinese in the field at the top of the window, choose a text from the Texts menu, or use Open a File… to read a PDF, a picture or a text file. \(what)"
        case .ios:
            return "Type or paste Chinese in the field at the bottom of the screen, tap Texts to choose a text, or tap the photo button to read a picture. \(what)"
        }
    }
}

/// What to show when there is no worksheet yet.
private struct WorksheetEmptyView<Actions: View>: View {
    let state: WorksheetEmptyState
    /// What can be done about it, in the words of the controls that are on
    /// the screen: the canvas that says what to do offers to do it.
    let actions: Actions

    var body: some View {
        ContentUnavailableView {
            Label(state.title, systemImage: "character.book.closed")
        } description: {
            Text(state.message)
        } actions: {
            actions
        }
    }
}
