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

    /// The system print panel crashes inside PrintCore when the print
    /// operation is made without a print info of its own, so the worksheet
    /// always brings one.
    ///
    /// AppKit keeps the paper in the units of the printer: a Mac with a
    /// printer reads back the size asked for to within a hundredth of a point,
    /// and a Mac with no printer at all keeps it in whole points, which is at
    /// most half a point away. Half a point is 0.18 mm; no sheet is cut
    /// differently by it, and the PDF the app writes is the size asked for
    /// exactly.
    @Test("the print info is on the paper of the worksheet")
    func thePrintInfoIsOnTheWorksheetPaper() throws {
        for paper in PaperSize.allCases {
            let layout = WorksheetLayout(paperSize: paper)

            let info = WorksheetPrinter.printInfo(for: layout)

            #expect(abs(info.paperSize.width - paper.width) < 0.5)
            #expect(abs(info.paperSize.height - paper.height) < 0.5)
        }
    }

    @Test("the print operation prints on the paper of the worksheet")
    func theOperationPrintsOnTheWorksheetPaper() throws {
        let operation = try WorksheetPrinter.printOperation(
            for: sheet,
            layout: WorksheetLayout(paperSize: .legal)
        )

        #expect(abs(operation.printInfo.paperSize.width - PaperSize.legal.width) < 0.5)
        #expect(abs(operation.printInfo.paperSize.height - PaperSize.legal.height) < 0.5)
    }

    @Test("the print info keeps the printer of the system")
    func thePrintInfoKeepsTheSystemPrinter() throws {
        let info = WorksheetPrinter.printInfo(for: .standard)

        #expect(info.printer.name == NSPrintInfo.shared.printer.name)
    }

    @Test("the print info is the app's own, not the shared one")
    func thePrintInfoIsNotTheSharedOne() throws {
        let shared = NSPrintInfo.shared
        let margin = shared.leftMargin

        let info = WorksheetPrinter.printInfo(for: .standard)
        info.leftMargin = margin + 10

        #expect(shared.leftMargin == margin)
    }
}
#endif
