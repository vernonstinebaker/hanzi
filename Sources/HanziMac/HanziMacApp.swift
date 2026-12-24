import HanziCore
import SwiftUI

@main
struct HanziMacApp: App {
    @State private var session = WorksheetSession()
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
        }
        .defaultSize(width: 1040, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .appInfo) {
                Button("Settings…") { isShowingSettings = true }
                    .keyboardShortcut(",", modifiers: .command)
            }

            CommandMenu("File") {
                Button("Open…") { isImporting = true }
                    .keyboardShortcut("o")
                Button("Page Setup…") { isShowingSettings = true }
                    .keyboardShortcut("p", modifiers: [.command, .shift])
                Divider()
                Button("Print Worksheet…") { printWorksheet() }
                    .keyboardShortcut("p")
                    .disabled(session.worksheet == nil)
            }

            CommandMenu("View") {
                Picker("Show Pages", selection: $session.navigation) {
                    ForEach(NavigationMode.allCases) { mode in
                        Text(mode.name).tag(mode)
                    }
                }
                Divider()
                Toggle("Show pinyin", isOn: $session.settings.showsPinyin)
                Toggle("Practice worksheet", isOn: $session.settings.showsGrid)
                Toggle("Tone colours", isOn: $session.settings.showsToneColors)
                Divider()
                Toggle("Two-finger swipe turns the page", isOn: $session.settings.swipesTurnPages)
            }

            CommandMenu("Go") {
                Button("Previous Page") { session.turnToPreviousPage() }
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                    .disabled(session.navigation != .paged)
                Button("Next Page") { session.turnToNextPage() }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                    .disabled(session.navigation != .paged)
            }
        }
    }

    /// Prints the worksheet through the system print panel, where the PDF
    /// menu saves it as a PDF.
    private func printWorksheet() {
        guard let worksheet = session.worksheet else { return }
        do {
            try WorksheetPrinter
                .printOperation(for: worksheet, layout: session.layout, title: session.pageTitle)
                .run()
        } catch {
            session.status = "The worksheet could not be printed: \(error.localizedDescription)"
        }
    }
}
