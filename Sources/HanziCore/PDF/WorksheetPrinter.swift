#if os(macOS)
import AppKit
import CoreGraphics
import PDFKit

/// Prints a worksheet through the system print panel.
///
/// The panel is the one every Mac app uses: it holds the paper size, and the
/// PDF menu in it saves the worksheet as a PDF. There is no separate export
/// button, because printing is the way a worksheet leaves the app.
@MainActor
public enum WorksheetPrinter {
    /// Something went wrong while preparing the print.
    public enum Failure: Error {
        /// The worksheet could not be made into a print operation.
        case cannotPrint
    }

    /// The worksheet as a document the print panel can print.
    public static func document(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        title: String? = nil,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> PDFDocument {
        try document(
            for: [WorksheetPage(id: 0, title: title ?? "", worksheet: worksheet)],
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
    }

    /// The sheets of a text as a document the print panel can print: a page
    /// for every sheet.
    public static func document(
        for pages: [WorksheetPage],
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> PDFDocument {
        let data = try WorksheetPDF.data(
            for: pages,
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
        guard let document = PDFDocument(data: data) else { throw WorksheetPDF.Failure.cannotWrite }
        return document
    }

    /// The print info a worksheet is printed with.
    ///
    /// The worksheet brings a print info of its own. An operation made
    /// without one crashes inside PrintCore as the system print panel opens,
    /// so the panel is never asked to print with nothing in its hands.
    ///
    /// The info keeps the printer and the choices of the system, on the
    /// paper the worksheet was laid out for, so the sheet that comes out of
    /// the printer is the sheet that was drawn.
    public static func printInfo(for layout: WorksheetLayout = .standard) -> NSPrintInfo {
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        info.paperSize = layout.paperSize.size
        return info
    }

    /// Shows the system page setup panel, and returns the paper that was
    /// chosen there, when a worksheet can be laid out on it.
    ///
    /// The panel is the one every Mac app uses. Hanzi lays worksheets out on
    /// four papers, so a paper it does not know is not adopted.
    @MainActor
    public static func choosePaper() -> PaperSize? {
        NSApp.runPageLayout(nil)
        let size = NSPrintInfo.shared.paperSize
        return PaperSize.allCases.first {
            abs($0.size.width - size.width) < 1 && abs($0.size.height - size.height) < 1
        }
    }

    /// A print operation for the worksheet, with the system print panel in
    /// front of it.
    public static func printOperation(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        title: String? = nil,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> NSPrintOperation {
        try printOperation(
            for: [WorksheetPage(id: 0, title: title ?? "", worksheet: worksheet)],
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
    }

    /// A print operation for the sheets of a text, with the system print
    /// panel in front of it.
    public static func printOperation(
        for pages: [WorksheetPage],
        layout: WorksheetLayout = .standard,
        showsPinyin: Bool = true,
        showsToneColors: Bool = false
    ) throws -> NSPrintOperation {
        let worksheetDocument = try document(
            for: pages,
            layout: layout,
            showsPinyin: showsPinyin,
            showsToneColors: showsToneColors
        )
        guard let operation = worksheetDocument.printOperation(
            for: printInfo(for: layout),
            scalingMode: .pageScaleNone,
            autoRotate: false
        ) else {
            throw Failure.cannotPrint
        }
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.jobTitle = "Hanzi Worksheet"
        return operation
    }
}
#endif
