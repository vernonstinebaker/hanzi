# ISSUES.md

Every problem found on the run that began on 26 December 2026, what was done about it, and how it
was checked. `Fixed` means a test bites on it and a mutation check proved the test bites.

## Found in the audit (before any change)

| # | Where | Problem | State |
| --- | --- | --- | --- |
| 1 | `WorksheetSession.buildWorksheets` | A text longer than one sheet is drawn as one sheet that is taller than the paper, while the PDF splits it into several pages: screen and paper disagree. | **fixed** — `WorksheetPaginator` cuts a page into sheets and the PDF writes a page for every sheet |
| 2 | `WorksheetLayout.rowsPerPage`, `WorksheetPDF` | The screen keeps room for the page heading inside the printable area and the PDF writes the title in the margin, so the two fit a different number of rows on the first page. | **fixed** — both count `rowsHeight(heading:)`, and the PDF writes the heading where the sheet carries it |
| 3 | `WorksheetSession.pdfData`, `HanziMacApp.printWorksheet` | Print and Share write only the page being shown, not the document. | **fixed** — both write every sheet |
| 4 | `WorksheetSession.importText`, `openPDF`, `openWord` | A file with no Chinese in it is accepted: the status says pages were read and the page is empty. | **fixed** — `show(text:from:)` refuses a file with no Chinese and leaves the text that was there alone; a picture with no Chinese does the same |
| 5 | `TextImporter.text(of:)` | A text file is decoded as UTF-8 only. A Chinese `.txt` in GB18030 or UTF-16 comes out as mojibake or nothing. | **fixed** — UTF-8, then UTF-16 with a byte order mark, then GB18030 |
| 6 | `TextImporter.kind(of:)` | Any extension that is not known is read as plain text, so an RTF, an HTML file or a binary comes out as garbage. | **fixed** — a picture is no longer read as text, empty data and data with a NUL in it are refused as `notText`, and every failure has a message of its own |
| 7 | `ImportableFiles.contentTypes`, `TextImporter` | The open panel offers Word documents on iOS, where they cannot be read, and the failure message is the generic one. | **fixed** — the Word types are left out on iOS, and a Word file that is opened there says it is read on the Mac |
| 8 | `CameraPicker` | The camera is opened without asking or checking: a reader who has refused the camera gets a black screen and no way forward. | **fixed** — `CameraAuthorization` asks first, and a refusal is answered with an alert that opens Settings; a device with no camera says so |
| 9 | `WorksheetRowView` | Tone colours do nothing in the practice worksheet, so the setting is dead in that mode. | **fixed** — the row, the group and the worksheet take `showsToneColors`, and the PDF writes the same colours as the sheet |
| 10 | `WorksheetCellView`, `ReadingUnitView` | No accessibility labels: a screen reader reads the character and the pinyin as two unrelated strings. | **fixed** — `WorksheetAccessibility` says a character, its punctuation, its pinyin and the name of its tone as one thing, and the pinyin drawn beside it is hidden from a screen reader |
| 11 | `PageNavigator`, `WorksheetCellView.isPractice` | Dead code: `PageNavigator` is used only by its own tests, and `isPractice` changes nothing. | **fixed** — `PageNavigator`, its tests and its project entry are gone, and `isPractice` is gone with its one use |
| 12 | `WorksheetFonts` | Characters fall back to the system face on iOS even where Kaiti SC is installed, and the pinyin face differs between the Mac (Bradley Hand) and the phone (rounded), although `AGENTS.md` settles on a rounded face. | **fixed** — `Kaiti SC` is looked for on iOS too, and the pinyin is the rounded face of the system on both platforms, in the PDF as well |
| 17 | `ContinuousPagesView` | In `Scroll` the page being read was the last page turned to, not the page at the top of the scroll: the window was named after a page the reader had scrolled past. | **fixed** — `scrollPosition` follows the scroll |
| 18 | `MacTextInputView` | The toolbar field kept the text the reader had typed after a text was chosen from the library, so it showed text that was not the text on the page. | **fixed** — a chosen text empties the field, and the field writes through `type(_:)` |
| 19 | `WorksheetLayout.readingRows(of:)` | A line could end with a single character on a row of its own. | **fixed** — the last two rows are balanced |
| 20 | `WorksheetLayout.readingClauseSpacing` | A clause was set off by more room than a Chinese comma already leaves, which made the reading column look loose. | **fixed** — the room after a clause is 0.18 of a character |
| 21 | both apps | No way to exercise the real app without a person at the keyboard: System Events is refused on this Mac and the screen cannot be captured. | **fixed** — a debug-only harness drives the window and draws it into a picture of its own |
| 13 | `Sources/HanziMobile/Info.plist` | `UIRequiredDeviceCapabilities` asks for `armv7` on an arm64-only app. | **fixed** — it asks for `arm64` |
| 14 | both `AppIcon.appiconset`s | No icon images at all: both apps ship with the default icon. | **fixed** — a generated icon in both catalogs; the Mac app's icon was read back from the built bundle and measured |
| 15 | `WorksheetPagesView` | No motion and therefore no Reduce Motion handling; the page turn is the system's. | **fixed** — a page turn on the Mac is a short cross-fade, and `WorksheetMotion` takes it away when the reader has asked for less motion |
| 16 | `HanziMobile` | No zoom on the phone or the tablet, and the iPad layout has not been looked at. | **partly fixed** — the phone and the tablet have a Zoom section in Page Setup; the iPad layout is still to be looked at in the test rounds |
| 22 | `Hanzi.xcodeproj` | `ReadingLayoutTests.swift` is in the SwiftPM package but was never registered in either Xcode test target, so its seven tests ran only under `swift test`. | **fixed** — it is registered in both targets, and so are the two new test files |
