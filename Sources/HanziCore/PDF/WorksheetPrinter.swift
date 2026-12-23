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
        title: String? = nil
    ) throws -> PDFDocument {
        let data = try WorksheetPDF.data(for: worksheet, layout: layout, title: title)
        guard let document = PDFDocument(data: data) else { throw WorksheetPDF.Failure.cannotWrite }
        return document
    }

    /// A print operation for the worksheet, with the system print panel in
    /// front of it.
    public static func printOperation(
        for worksheet: Worksheet,
        layout: WorksheetLayout = .standard,
        title: String? = nil
    ) throws -> NSPrintOperation {
        let worksheetDocument = try document(for: worksheet, layout: layout, title: title)
        guard let operation = worksheetDocument.printOperation(for: nil, scalingMode: .pageScaleNone, autoRotate: false) else {
            throw Failure.cannotPrint
        }
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.jobTitle = "Hanzi Worksheet"
        return operation
    }
}
#endif
