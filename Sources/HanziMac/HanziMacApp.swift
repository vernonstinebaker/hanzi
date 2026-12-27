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
            HanziMacCommands(
                session: session,
                isShowingSettings: $isShowingSettings,
                isImporting: $isImporting,
                printWorksheet: printWorksheet
            )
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
}

/// The commands of the app, in the menus the system owns.
///
/// No item here is gated, and that is deliberate. The menus are built once,
/// when the app starts with nothing on the page. The commands are laid out
/// again when the text changes, but the items of the menu bar are not rebuilt:
/// an item that was disabled then stays disabled, with no target and no action,
/// and AppKit matches the key equivalent of an item that is disabled and does
/// nothing with it. A gate read from the text at that moment therefore leaves
/// ⌥⌘←, ⌥⌘→ and ⌘P dead for as long as the app runs, and nothing in the app can
/// put them right. The commands act when they are asked and do nothing when
/// there is nothing to do; the controls of the window, which are laid out again
/// whenever the text changes, are the ones that say what can be done
/// (`CommandAvailability`).
///
/// The items go into the menus the system owns, in the places a Mac app puts
/// them; the pages are turned from a `Go` menu, as they are in the apps that
/// show a document page by page.
struct HanziMacCommands: Commands {
    @Bindable var session: WorksheetSession
    @Binding var isShowingSettings: Bool
    @Binding var isImporting: Bool
    let printWorksheet: () -> Void

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open…") { isImporting = true }
                .keyboardShortcut("o")

            // The texts that come with the app are in the File menu as
            // well as in the toolbar, so that a reader who looks for
            // something to read in the File menu finds it.
            Menu("Texts") {
                ForEach(TextLibrary.builtIn) { document in
                    Button(document.title) { session.choose(document) }
                }
            }
        }

        CommandGroup(replacing: .printItem) {
            Button("Print…") { printWorksheet() }
                .keyboardShortcut("p")
        }

        CommandGroup(after: .sidebar) {
            Picker("Show Pages", selection: $session.navigation) {
                ForEach(NavigationMode.allCases) { mode in
                    Text(mode.name).tag(mode)
                }
            }

            Toggle("Show Pinyin", isOn: $session.settings.showsPinyin)
            Toggle("Practice Worksheet", isOn: $session.settings.showsGrid)
            Toggle("Colour Pinyin by Tone", isOn: $session.settings.showsToneColors)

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
        //
        // The keys are ⌥⌘← and ⌥⌘→, and not ⌘← and ⌘→: the system
        // changes the keyboard layout with ⌘← and ⌘→ when the reader
        // writes in Chinese, and an app that took them would take the
        // reader's keyboard away from them.
        CommandMenu("Go") {
            Button("First Page") { session.turnToFirstPage() }
            Button("Previous Page") { session.turnToPreviousPage() }
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
            Button("Next Page") { session.turnToNextPage() }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
            Button("Last Page") { session.turnToLastPage() }
        }
    }
}

/// The preferences of the app: what the Mac does that the page itself does
/// not decide.
struct MacSettingsView: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        Form {
            Section("Reading") {
                Toggle("Swipe between pages turns the page", isOn: $session.settings.swipesTurnPages)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .padding(.vertical, 8)
    }
}
