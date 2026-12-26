# ISSUES.md

Every problem found on the run that began on 26 December 2026, what was done about it, and how it
was checked. `Fixed` means a test bites on it and a mutation check proved the test bites.

## Found in the audit (before any change)

| # | Where | Problem | State |
| --- | --- | --- | --- |
| 1 | `WorksheetSession.buildWorksheets` | A text longer than one sheet is drawn as one sheet that is taller than the paper, while the PDF splits it into several pages: screen and paper disagree. | open |
| 2 | `WorksheetLayout.rowsPerPage`, `WorksheetPDF` | The screen keeps room for the page heading inside the printable area and the PDF writes the title in the margin, so the two fit a different number of rows on the first page. | open |
| 3 | `WorksheetSession.pdfData`, `HanziMacApp.printWorksheet` | Print and Share write only the page being shown, not the document. | open |
| 4 | `WorksheetSession.importText`, `openPDF`, `openWord` | A file with no Chinese in it is accepted: the status says pages were read and the page is empty. | open |
| 5 | `TextImporter.text(of:)` | A text file is decoded as UTF-8 only. A Chinese `.txt` in GB18030 or UTF-16 comes out as mojibake or nothing. | open |
| 6 | `TextImporter.kind(of:)` | Any extension that is not known is read as plain text, so an RTF, an HTML file or a binary comes out as garbage. | open |
| 7 | `ImportableFiles.contentTypes`, `TextImporter` | The open panel offers Word documents on iOS, where they cannot be read, and the failure message is the generic one. | open |
| 8 | `CameraPicker` | The camera is opened without asking or checking: a reader who has refused the camera gets a black screen and no way forward. | open |
| 9 | `WorksheetRowView` | Tone colours do nothing in the practice worksheet, so the setting is dead in that mode. | open |
| 10 | `WorksheetCellView`, `ReadingUnitView` | No accessibility labels: a screen reader reads the character and the pinyin as two unrelated strings. | open |
| 11 | `PageNavigator`, `WorksheetCellView.isPractice` | Dead code: `PageNavigator` is used only by its own tests, and `isPractice` changes nothing. | open |
| 12 | `WorksheetFonts` | Characters fall back to the system face on iOS even where Kaiti SC is installed, and the pinyin face differs between the Mac (Bradley Hand) and the phone (rounded), although `AGENTS.md` settles on a rounded face. | open |
| 13 | `Sources/HanziMobile/Info.plist` | `UIRequiredDeviceCapabilities` asks for `armv7` on an arm64-only app. | open |
| 14 | both `AppIcon.appiconset`s | No icon images at all: both apps ship with the default icon. | open |
| 15 | `WorksheetPagesView` | No motion and therefore no Reduce Motion handling; the page turn is the system's. | open |
| 16 | `HanziMobile` | No zoom on the phone or the tablet, and the iPad layout has not been looked at. | open |
