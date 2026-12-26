import HanziCore
import SwiftUI

@main
struct HanziMacApp: App {
    // The app starts with nothing on the page. A text the reader did not
    // put there looks like a document of their own, and says nothing about
    // what the app is for: the empty canvas says it instead.
    @State private var session = WorksheetSession(text: "")
    @State private var isShowingSettings = true
    @State private var isImporting = false

    var body: some Scene {
        WindowGroup("Hanzi") {
            MacContentView(
                session: session,
                isShowingSettings: $isShowingSettings,
                isImporting: $isImporting,
                printWorksheet: printWorksheet
            )
            .task {
                #if DEBUG
                SnapshotHarness.runIfRequested(
                    session: session,
                    setShowingSettings: { isShowingSettings = $0 },
                    setImporting: { isImporting = $0 }
                )
                #endif
            }
        }
        .defaultSize(width: 1040, height: 760)
        // The window is never resized to fit what is on the page: it is the
        // size it was given, and its least size is the least size of what it
        // shows. A window that grew to fit its content grew past the bottom
        // of the screen, and took the bar that turns the pages and the
        // message under the page with it.
        .windowResizability(.contentMinSize)
        .commands {
            // The items go into the menus the system owns, in the places a
            // Mac app puts them: a menu of the app's own would be a second
            // File or a second View beside the real one.
            CommandGroup(replacing: .newItem) {
                Button("Open…") { isImporting = true }
                    .keyboardShortcut("o")
            }

            CommandGroup(after: .importExport) {
                Button("Page Setup…") { pageSetup() }
                    .keyboardShortcut("p", modifiers: [.command, .shift])
            }

            CommandGroup(replacing: .printItem) {
                Button("Print…") { printWorksheet() }
                    .keyboardShortcut("p")
                    .disabled(session.worksheet == nil)
            }

            CommandGroup(after: .sidebar) {
                Picker("Show Pages", selection: $session.navigation) {
                    ForEach(NavigationMode.allCases) { mode in
                        Text(mode.name).tag(mode)
                    }
                }

                Toggle("Show pinyin", isOn: $session.settings.showsPinyin)
                Toggle("Practice worksheet", isOn: $session.settings.showsGrid)
                Toggle("Colour pinyin by tone", isOn: $session.settings.showsToneColors)

                Divider()

                Toggle("Show Inspector", isOn: $isShowingSettings)
                    .keyboardShortcut("i", modifiers: [.command, .option])
            }

            CommandGroup(after: .toolbar) {
                Button("Zoom In") { session.zoomIn() }
                    .keyboardShortcut("=", modifiers: .command)
                Button("Zoom Out") { session.zoomOut() }
                    .keyboardShortcut("-", modifiers: .command)
                Button("Actual Size") { session.zoomToActualSize() }
                    .keyboardShortcut("0", modifiers: .command)
                Button("Zoom to Fit") { session.zoomToFit() }
                    .keyboardShortcut("9", modifiers: .command)
            }

            // The pages are turned in both ways of showing them: the bar
            // under the page and these items do the same thing, and a text
            // of one page has nowhere else to be.
            CommandMenu("Go") {
                Button("First Page") { session.turnToFirstPage() }
                    .disabled(session.pages.count < 2)
                Button("Previous Page") { session.turnToPreviousPage() }
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                    .disabled(session.pages.count < 2)
                Button("Next Page") { session.turnToNextPage() }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                    .disabled(session.pages.count < 2)
                Button("Last Page") { session.turnToLastPage() }
                    .disabled(session.pages.count < 2)
            }
        }

        // ⌘, opens the preferences of the app, as it does in every Mac app.
        Settings {
            MacSettingsView(session: session)
        }
    }

    /// Prints the worksheet through the system print panel, where the PDF
    /// menu saves it as a PDF.
    private func printWorksheet() {
        guard !session.pages.isEmpty else { return }
        do {
            // The whole text is printed, as it is in every other app: the
            // page being read is not the only page of the document.
            try WorksheetPrinter
                .printOperation(
                    for: session.pages,
                    layout: session.layout,
                    showsPinyin: session.settings.showsPinyin,
                    showsToneColors: session.settings.showsToneColors
                )
                .run()
        } catch {
            session.status = "The worksheet could not be printed. Try again, or save it as a PDF from the print panel."
        }
    }

    /// Shows the system page setup, and lays the worksheet out on the paper
    /// that was chosen there.
    private func pageSetup() {
        guard let paper = WorksheetPrinter.choosePaper() else {
            session.status = "Hanzi lays worksheets out on A4, Letter, A5 and Legal: the paper was left as it was."
            return
        }
        session.settings.paperSize = paper
        session.status = "The paper is now \(String(localized: paper.name))."
    }
}

/// The preferences of the app: what the Mac does that the page itself does
/// not decide.
struct MacSettingsView: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Form {
            Section("Reading") {
                Toggle("Two-finger swipe turns the page", isOn: $session.settings.swipesTurnPages)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .padding(.vertical, 8)
    }
}
