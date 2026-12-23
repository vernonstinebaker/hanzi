import HanziCore
import SwiftUI

@main
struct HanziMacApp: App {
    @State private var session = WorksheetSession()

    var body: some Scene {
        WindowGroup("Hanzi") {
            MacContentView(session: session)
        }
        .defaultSize(width: 900, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("File") {
                Button("Print…") { printWorksheet() }
                    .keyboardShortcut("p")
                    .disabled(session.worksheet?.isEmpty ?? true)
            }
        }
    }

    /// Prints the worksheet through the system print panel, where the PDF
    /// menu saves it as a PDF.
    private func printWorksheet() {
        guard let worksheet = session.worksheet else { return }
        do {
            try WorksheetPrinter.printOperation(for: worksheet).run()
        } catch {
            session.status = "The worksheet could not be printed: \(error.localizedDescription)"
        }
    }
}
