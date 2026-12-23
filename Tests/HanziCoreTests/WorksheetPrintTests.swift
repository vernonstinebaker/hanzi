#if os(macOS)
import PDFKit
import Testing
@testable import HanziCore

/// Printing is a Mac affair: the phone has no print panel, and shares the
/// PDF instead.
@Suite("Worksheet printing")
@MainActor
struct WorksheetPrintTests {
    private let sheet = WorksheetBuilder().build(from: "天下田鸟家小桥片")

    @Test("the print operation opens the system print panel")
    func thePrintPanelIsShown() throws {
        let operation = try WorksheetPrinter.printOperation(for: sheet)

        #expect(operation.showsPrintPanel)
    }

    @Test("the printed document has the pages of the worksheet")
    func theDocumentHasThePages() throws {
        let document = try WorksheetPrinter.document(for: sheet)

        #expect(document.pageCount == 1)
    }

    @Test("a long worksheet prints over several pages")
    func aLongWorksheetPrintsOverSeveralPages() throws {
        let text = String(repeating: "天下田鸟家小桥片两见江莲尖夏边校", count: 8)
        let document = try WorksheetPrinter.document(for: WorksheetBuilder().build(from: text))

        #expect(document.pageCount > 1)
    }
}
#endif
