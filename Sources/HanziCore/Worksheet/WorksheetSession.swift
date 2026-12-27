import CoreGraphics
import Foundation
import ImageIO
import Observation

/// The room an app has to read a file the reader picked.
///
/// A file chosen in the open panel or in the file importer is one the app has
/// to ask for: it asks for the access before it reads the file and gives the
/// access back when it has finished. A file inside the app's own container
/// needs none of this, and asking for it there does nothing, so a file that
/// was not granted is read all the same.
public struct FileAccess: Sendable {
    /// Asks for access to the file. The answer says whether the app has it.
    public var begin: @Sendable (URL) -> Bool
    /// Gives the access back.
    public var end: @Sendable (URL) -> Void

    public init(begin: @escaping @Sendable (URL) -> Bool, end: @escaping @Sendable (URL) -> Void) {
        self.begin = begin
        self.end = end
    }

    /// The access the system gives.
    public static let system = FileAccess(
        begin: { $0.startAccessingSecurityScopedResource() },
        end: { $0.stopAccessingSecurityScopedResource() }
    )
}

/// What the app shows, and what it can do with what the user gives it.
///
/// The model lives in the library so that the Mac app and the phone app
/// behave the same way.
@Observable
@MainActor
public final class WorksheetSession {
    /// The Chinese the user typed, pasted, or read from a picture.
    public var text: String = ""
    /// The text being written out, as pages.
    public private(set) var document: TextDocument
    /// The pages of the text, one worksheet each.
    public private(set) var pages: [WorksheetPage] = []
    /// The page being shown.
    public private(set) var index: Int = 0
    /// What the reader has chosen in the settings.
    public var settings: WorksheetSettings {
        didSet {
            store.save(settings)
            // A paper or a character size that changed lays the pages out
            // again, so the rows follow the paper.
            if oldValue.layout != settings.layout { relayout() }
            // Pages shown another way are a canvas that has just been made:
            // it is asked to show the page being read.
            if oldValue.navigation != settings.navigation { askTheCanvasToShow(index) }
            // A zoom, and a page shown as a worksheet or as a page to read,
            // lay the sheets out another way: a page zoomed is wider than
            // the canvas and starts at its leading edge, and the text of a
            // page is cut another way when it is shown as a worksheet, so
            // that the same place in the scroll is another page. The page
            // being read is asked for again.
            if oldValue.zoom != settings.zoom || oldValue.showsGrid != settings.showsGrid {
                askTheCanvasToShow(index)
            }
        }
    }
    /// What happened last, shown under the input.
    public var status: String = ""
    /// Whether a picture is being read.
    public private(set) var isReading = false
    /// How many times the canvas has been asked to show a page.
    ///
    /// The page being read and the page the canvas shows are two things. The
    /// reader scrolls, and the canvas says which page is at its top: that is
    /// not an ask to scroll, the page is already where the reader put it. A
    /// page the reader *turns to* is one the canvas has to be shown, and this
    /// counts those asks, so that a canvas that has just been made knows it
    /// has to scroll to the page the reader is on.
    public private(set) var scrollRequest = 0
    /// The page the canvas was last asked to show.
    public private(set) var scrollTarget = 0
    /// How many times the text on the canvas has been replaced.
    ///
    /// A canvas whose text is replaced keeps the scroll it had, and the
    /// scroll of a canvas that is asked to show a page while its sheets are
    /// still being laid out can be left hundreds of points from the page. A
    /// canvas that is made again starts at the top of the text, which is
    /// where a text that has just been chosen or typed is read from.
    public private(set) var textGeneration = 0

    private let builder: WorksheetBuilder
    private let reader: WorksheetReader
    private let store: SettingsStore
    private let fileAccess: FileAccess
    /// The reading of every character of every page.
    ///
    /// Reading the text is slow, and laying it out again does not need it
    /// read again: a change of paper or of character size only cuts the rows
    /// a different way.
    private var annotatedPages: [[AnnotatedCharacter]] = []

    public init(
        text: String = "天下田鸟家小桥片",
        builder: WorksheetBuilder = WorksheetBuilder(),
        reader: WorksheetReader = WorksheetReader(),
        store: SettingsStore = SettingsStore(),
        fileAccess: FileAccess = .system
    ) {
        self.text = text
        self.builder = builder
        self.reader = reader
        self.store = store
        self.fileAccess = fileAccess
        self.settings = store.load()
        self.document = TextDocument.make(id: "typed", title: "", text: text)
        annotatePages()
        buildWorksheets()
    }

    /// The worksheet on screen: the page being shown.
    public var worksheet: Worksheet? {
        pages.indices.contains(index) ? pages[index].worksheet : nil
    }

    /// The layout of the worksheet on the paper.
    public var layout: WorksheetLayout {
        settings.layout
    }

    /// The name of the page being shown, when the text has more than one.
    public var pageTitle: String? {
        pages.indices.contains(index) ? pages[index].title : nil
    }

    /// The name of the text being read: the title of a text that has one,
    /// the first words of a text the reader typed, and the name every
    /// document without a name is given.
    ///
    /// A window named after the app says nothing about what is in it, and a
    /// reader with two windows open has no way of telling them apart.
    public var documentName: String {
        if !document.title.isEmpty { return document.title }
        let first = text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        guard !first.isEmpty else { return "Untitled" }
        guard first.count > Self.nameLength else { return first }
        return String(first.prefix(Self.nameLength)) + "…"
    }

    /// How many characters of a typed text its name is made of.
    private static let nameLength = 12

    /// The name of the window: the text being read, the page of it, and the
    /// place in the text when the text has more than one page.
    public var windowTitle: String {
        var parts = [documentName]
        if let pageTitle, !pageTitle.isEmpty, pageTitle != documentName {
            parts.append(pageTitle)
        }
        if pages.count > 1 {
            parts.append("\(index + 1) of \(pages.count)")
        }
        return parts.joined(separator: " · ")
    }

    /// Where the reader is in the text: "Page 4 of 151", and nothing at all
    /// for a text of one page, which has nowhere else to be.
    public var pagePosition: String {
        pages.count > 1 ? "Page \(index + 1) of \(pages.count)" : ""
    }

    /// The page being shown.
    ///
    /// Setting it turns to that page, keeping inside the text.
    public var selectedPage: Int {
        get { index }
        set { go(to: newValue) }
    }

    /// How the pages are shown.
    public var navigation: NavigationMode {
        get { settings.navigation }
        set { settings.navigation = newValue }
    }

    /// The text in the field the reader types in, as a binding the field
    /// can be made from.
    ///
    /// The field of the Mac toolbar and the bar of the phone are made from
    /// this key path rather than from a closure that reads and writes the
    /// text.
    public var typedText: String {
        get { text }
        set { type(newValue) }
    }

    /// The reader typed or pasted into the field.
    ///
    /// The field of the Mac toolbar and the bar of the phone write the text
    /// through here, so that a text chosen from the library can empty the
    /// field without being taken for something the reader typed.
    public func type(_ new: String) {
        guard new != text else { return }
        text = new
        rebuild()
    }

    /// Lays the text out as a worksheet.
    public func rebuild() {
        document = TextDocument.make(id: "typed", title: "", text: text)
        index = 0
        textGeneration += 1
        annotatePages()
        buildWorksheets(keepingPlace: false)
        askTheCanvasToShow(index)
        // What the reader typed is what the status speaks of, and the news
        // of a file that was opened earlier does not stay on while
        // something else is typed.
        status = whatWasTyped()
    }

    /// What the app says about what the reader typed.
    ///
    /// A text with no Chinese in it is said so, rather than leaving an empty
    /// page with nothing to explain it. So is a text whose words are not
    /// all on the page: words that were left out without a word about it
    /// read as words the app has lost.
    private func whatWasTyped() -> String {
        if text.isEmpty { return "" }
        guard text.contains(where: \.isChinese) else {
            return "No Chinese characters were found in what you typed. Paste Chinese text, or choose one of the built-in texts."
        }

        let written = Set(
            pages
                .flatMap { $0.worksheet.groups }
                .flatMap(\.rows)
                .flatMap(\.cells)
                .map(\.character)
        )
        // Nothing was written at all: the canvas itself says why.
        guard !written.isEmpty else { return "" }

        let leftOut = text.contains { character in
            !character.isWhitespace
                && !character.isPunctuation
                && !written.contains(character)
        }
        return leftOut
            ? "Only the Chinese characters are shown; the rest of what you typed was left out."
            : ""
    }

    /// Lays the pages out again, with the settings the reader has chosen.
    public func relayout() {
        buildWorksheets()
        // The sheets are cut another way: the page the reader was on is
        // shown again, from its top.
        askTheCanvasToShow(index)
    }

    /// Shows a text the reader has chosen.
    public func choose(_ document: TextDocument) {
        self.document = document
        // The field in the toolbar is where the reader types. It held the
        // text they typed, which is not the text now on the page: it is
        // emptied rather than left saying something else.
        text = ""
        index = 0
        textGeneration += 1
        annotatePages()
        buildWorksheets(keepingPlace: false)
        askTheCanvasToShow(index)
        status = ""
    }

    /// Reads a text out of a file and shows it.
    public func importText(from url: URL) {
        do {
            show(text: try TextImporter.text(of: url), from: url)
        } catch {
            status = failure(error, in: url)
        }
    }

    /// Shows the text of a file, when there is Chinese in it to read.
    ///
    /// A file with no Chinese in it does not replace what the reader is
    /// reading: the app says so instead.
    private func show(text: String, from url: URL) {
        guard text.contains(where: \.isChinese) else {
            status = "No Chinese characters were found in \(url.lastPathComponent). Choose a file with Chinese text in it. The text on the page is unchanged."
            return
        }
        choose(TextDocument.make(
            id: url.lastPathComponent,
            title: url.deletingPathExtension().lastPathComponent,
            text: text
        ))
        status = "Read \(WorksheetSession.count(pages.count, "page", "pages")) from \(url.lastPathComponent)."
    }

    /// A count as a reader would say it: "1 page" and "2 pages".
    private static func count(_ number: Int, _ singular: String, _ plural: String) -> String {
        "\(number) \(number == 1 ? singular : plural)"
    }

    /// What the app says when a file cannot be read.
    ///
    /// Every message says what happened, what to do about it, and that the
    /// text on the page was left as it was: a reader who is told a file
    /// failed otherwise has no way of knowing that nothing was lost.
    private func failure(_ error: Error, in url: URL) -> String {
        let name = url.lastPathComponent
        let unchanged = "The text on the page is unchanged."
        switch error as? TextImporter.Failure {
        case .empty:
            return "\(name) is empty. Choose a file with text in it. \(unchanged)"
        case .notText:
            return "\(name) is not a text file Hanzi can read. Hanzi reads text files, PDFs and pictures. \(unchanged)"
        case .wordIsReadOnTheMac:
            return "Word documents are read on the Mac: \(name) was not opened. Save it as a PDF or as a text file and open that here. \(unchanged)"
        case .unreadable:
            return "\(name) could not be read. It may be damaged or password-protected: try another file. \(unchanged)"
        case nil:
            return "\(name) could not be opened. Check that the file is still there, then try again. \(unchanged)"
        }
    }

    /// Turns to a page, keeping inside the text.
    public func go(to page: Int) {
        index = min(max(0, page), max(0, pages.count - 1))
        askTheCanvasToShow(index)
    }

    /// The page at the top of the canvas, which is the page being read.
    ///
    /// The canvas says which page is at its top as the reader scrolls. That
    /// is not an ask to scroll: the page is already where the reader put it,
    /// and asking for it again would pull it to the top of the canvas.
    public func follow(_ page: Int) {
        guard pages.indices.contains(page) else { return }
        index = page
    }

    /// Asks the canvas to show a page, from the top of what it shows.
    private func askTheCanvasToShow(_ page: Int) {
        scrollTarget = page
        scrollRequest += 1
    }

    /// Turns to the next page, if there is one.
    public func turnToNextPage() {
        if index + 1 < pages.count { go(to: index + 1) }
    }

    /// Turns to the page before, if there is one.
    public func turnToPreviousPage() {
        if index > 0 { go(to: index - 1) }
    }

    /// Turns to the first page.
    public func turnToFirstPage() {
        go(to: 0)
    }

    /// Turns to the last page.
    public func turnToLastPage() {
        go(to: max(0, pages.count - 1))
    }

    /// Reads the Chinese out of a picture and lays it out as a worksheet.
    public func read(image: CGImage) async {
        isReading = true
        defer { isReading = false }
        do {
            let read = try await reader.read(from: image)
            // A picture with no Chinese in it does not replace what the
            // reader is reading.
            guard !read.worksheet.isEmpty else {
                status = "No Chinese characters were found in that picture. Take a clearer photo, or type the text instead. The text on the page is unchanged."
                return
            }
            // The text is kept as it was written: the punctuation and the
            // lines of the picture stay in it.
            text = read.text
            rebuild()
            status = "Read \(WorksheetSession.count(read.worksheet.characterCount, "character", "characters")) from the picture."
        } catch {
            pictureCouldNotBeRead()
        }
    }

    /// What the app says when a picture the reader chose could not be
    /// opened: the photo library gave nothing back.
    ///
    /// The words live here so that they are tested: a view cannot be asked
    /// what it says.
    public func pictureCouldNotBeOpened() {
        status = "That picture could not be opened. Choose another picture, or type the text instead. The text on the page is unchanged."
    }

    /// What the app says when a picture could not be read as a picture.
    public func pictureCouldNotBeRead() {
        status = "That picture could not be read. Choose another picture, or type the text instead. The text on the page is unchanged."
    }

    /// Reads the Chinese out of an image file.
    public func read(file: URL) async {
        do {
            let data = try Data(contentsOf: file)
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                status = "That file is not a picture. Choose a picture, a PDF or a text file. The text on the page is unchanged."
                return
            }
            await read(image: image)
        } catch {
            status = "That file could not be opened. Check that the file is still there, then try again. The text on the page is unchanged."
        }
    }

    /// Opens a file the reader chose: a picture to read, a PDF, a Word
    /// document, or a text.
    ///
    /// A file the reader picks is one the app has to ask for: the access is
    /// asked for before the file is read and given back when it has been,
    /// whether or not it could be read.
    public func open(file url: URL) async {
        let granted = fileAccess.begin(url)
        defer { if granted { fileAccess.end(url) } }

        switch TextImporter.kind(of: url) {
        case .image:
            await read(file: url)
        case .text:
            importText(from: url)
        case .pdf:
            await openPDF(url)
        case .word:
            openWord(url)
        }
    }

    /// The scale the canvas last drew a fitted page at.
    ///
    /// The canvas says what it fitted, so that a step up from fit is a
    /// quarter bigger than the page the reader is looking at, and not a
    /// quarter bigger than the printed page: on a phone a fitted page is
    /// about half its printed size, and a first step to 125 % would be more
    /// than twice as big as what was on the screen. It is not saved: it is
    /// what the window on this screen fits, and no setting.
    public var fittedScale: CGFloat?

    /// Shows the page a quarter bigger.
    public func zoomIn() {
        settings.zoom = WorksheetZoom.up(from: steppedZoom)
    }

    /// Shows the page a quarter smaller.
    public func zoomOut() {
        settings.zoom = WorksheetZoom.down(from: steppedZoom)
    }

    /// The zoom a step is taken from: the zoom the reader chose, or the
    /// page the canvas fitted when they chose none.
    public var steppedZoom: CGFloat {
        settings.zoom ?? fittedScale ?? 1
    }

    /// Shows the page at the size it is printed.
    public func zoomToActualSize() {
        settings.zoom = 1
    }

    /// Shows the whole page, fitted to the window.
    public func zoomToFit() {
        settings.zoom = nil
    }

    /// What the commands of the app may offer, from the text on the page.
    ///
    /// The menus of the Mac are told this, so that a command which would
    /// change nothing is not offered rather than left looking as though it
    /// would do something.
    public var commandAvailability: CommandAvailability {
        CommandAvailability(
            pageCount: pages.count,
            index: index,
            showsPinyin: settings.showsPinyin,
            zoom: settings.zoom,
            steppedFrom: steppedZoom
        )
    }

    /// Opens a PDF: the text it carries, or the pictures of its pages when
    /// it is a scan.
    private func openPDF(_ url: URL) async {
        if let text = try? TextImporter.text(of: url), text.contains(where: \.isChinese) {
            show(text: text, from: url)
            return
        }
        await read(pdf: url)
    }

    /// Reads the pages of a PDF as pictures.
    private func read(pdf url: URL) async {
        isReading = true
        defer { isReading = false }
        do {
            var lines: [String] = []
            for image in try TextImporter.pageImages(of: url) {
                let read = try await reader.read(from: image)
                if !read.text.isEmpty { lines.append(read.text) }
            }
            show(text: lines.joined(separator: "\n"), from: url)
        } catch {
            status = failure(error, in: url)
        }
    }

    /// Opens a Word document.
    private func openWord(_ url: URL) {
        do {
            show(text: try TextImporter.text(of: url), from: url)
        } catch {
            status = failure(error, in: url)
        }
    }

    /// The text as a PDF: a page for every sheet of it.
    public func pdfData() -> Data? {
        guard !pages.isEmpty else { return nil }
        do {
            // The page carries what the sheet on the screen carries: the
            // pinyin the reader asked for, in the colours they asked for.
            return try WorksheetPDF.data(
                for: pages,
                layout: layout,
                showsPinyin: settings.showsPinyin,
                showsToneColors: settings.showsToneColors
            )
        } catch {
            status = "The worksheet could not be written as a PDF. Try again."
            return nil
        }
    }

    /// Lays out every page of the text as sheets of paper.
    ///
    /// The characters keep the order of the text they are written from: the
    /// rows are cut to fit the paper, and nothing is moved to another row. A
    /// text that is longer than a sheet is cut into as many sheets as it
    /// needs, so that no sheet is taller than the paper it is printed on.
    ///
    /// - Parameter keepingPlace: whether the reader stays on the character
    ///   they were reading when the sheets are laid out again. A new text
    ///   starts at its first sheet instead.
    private func buildWorksheets(keepingPlace: Bool = true) {
        let place = keepingPlace ? pages.indices.contains(index)
            ? pages[index].worksheet.groups.first?.rows.first?.cells.first?.id
            : nil
            : nil

        let paginator = WorksheetPaginator(layout: layout, builder: builder)
        var built: [WorksheetPage] = []
        for (number, page) in document.pages.enumerated() {
            built += paginator.sheets(
                of: annotatedPages[number],
                title: page.title,
                source: page.text
            )
        }
        pages = built.enumerated().map {
            WorksheetPage(id: $0.offset, title: $0.element.title, worksheet: $0.element.worksheet)
        }

        if let place, let found = pages.firstIndex(where: { page in
            page.worksheet.groups.contains { group in
                group.rows.contains { row in row.cells.contains { $0.id == place } }
            }
        }) {
            index = found
        } else {
            index = min(index, max(0, pages.count - 1))
        }
    }

    /// Reads every character of every page.
    private func annotatePages() {
        annotatedPages = document.pages.map { builder.annotate($0.text) }
    }
}
