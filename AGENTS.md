# AGENTS.md — Hanzi

Guidance for AI coding agents working on `Hanzi` (`git@orangepi:vds/hanzi.git`).

A SwiftUI app for macOS, iOS, and iPadOS that turns Chinese characters into a
handwriting-practice worksheet with their pinyin under each character. Inherits
the shared rules in `../AGENTS.md`. `PLAN.md` is the task tracker.

## Decisions

- **Language/platform:** Swift 6.4, strict concurrency. One SwiftPM package with the
  library `HanziCore`; one Xcode project, `Hanzi.xcodeproj`, holding the macOS app
  `HanziMac` (product `Hanzi.app`) and the iOS/iPadOS app `HanziMobile`
  (product `HanziMobile.app`, `TARGETED_DEVICE_FAMILY` 1,2). The Xcode project is
  the JSON `project.xcproj` format, hand-maintained and canonicalized with
  `xcprojformatter --update`. It references the local SwiftPM package
  (`"packages": [{"kind": "local", "path": "."}]`) rather than repeating the source
  list, so `Sources/HanziCore` is compiled once by the package and linked into both
  apps.
- **No third-party dependencies.** Everything is Apple frameworks: Vision for OCR,
  SwiftUI for the worksheet, CoreGraphics for PDF export. The pinyin data is vendored
  text, not a package.
- **Data:** `Vendor/pinyin-data.txt` and `Vendor/phrase-pinyin-data.txt`, both from
  mozillazg and both MIT licensed. `Scripts/GeneratePinyinData.swift` parses them and
  emits `Sources/HanziCore/Pinyin/PinyinTableData.swift`: one zlib-compressed,
  base64-encoded string literal. The data lives in Swift source rather than a bundle
  resource so the library behaves identically under SwiftPM and Xcode with no resource
  plumbing. Regenerate with `swift Scripts/GeneratePinyinData.swift`.
- **Order of the text:** the worksheet keeps the order of the text it is written from. The
  grouping by 介音 that the reference worksheet used to carry — `i`, `u`, and `ü` groups of
  the leading medial of the final — is gone from what the app shows, because it moved the
  characters out of the order they were read in. `WorksheetBuilder.build(from:)` still builds
  the grouped form for the reference sheet; the session builds the ungrouped one.
- **The text on the sheet:** the punctuation is written with the characters, and a line of the text
  starts a new row. `Character.isChinesePunctuation` is the list of marks that are kept; the
  recogniser writes the lines of a picture as the lines of the text. No cell is left empty: a row is
  only as long as the text in it, and there are no blank rows of practice squares at the end.
- **Read first, write second:** the app shows a text as a page to read — the characters on their own
  with the pinyin under each, flowing like the lines of a book, on the warm off-white of paper rather
  than white. The 田字格 worksheet is a mode the reader turns on (`settings.showsGrid`), and it is
  what the printer makes. A comma is written with the character before it: it has no square of its
  own, it keeps no room for a pinyin it does not have, and it never opens a row.
- **The window:** the Mac keeps the text field in the toolbar, its actions on the trailing side, and
  the display settings in an inspector (`.inspector(isPresented:)`); the View menu carries the same
  toggles. The window is named after the text and the page being read
  (`WorksheetSession.windowTitle`), never after the settings: the settings view sets no title of its
  own, and the sheet on the phone names itself. The inspector pane is opaque, so that nothing behind
  the window can colour the edge between the page and the settings, and it only carries the worksheet
  section while the squares are on. No border between the page and the inspector is drawn by hand.
- **SwiftUI guidance:** the views follow Apple's guidance in `~/.agents/skills/swiftui-specialist`:
  every `ForEach` element has a stable identity of its own (never the offset), every section is a
  view type of its own, bindings are made from key paths rather than closures, and a name the reader
  sees is a `LocalizedStringResource` rather than a `String`. `HanziCore` is a Swift package
  with no resources, so its strings are not in a catalogue: if the app is ever translated, the
  package needs a `Localizable.xcstrings` of its own and `bundle: #bundle` on its literals.
- **The layout owns the sizes.** `WorksheetLayout` is the one place that knows how big a
  character is, how many fit across the paper, and how many rows fit down it: the screen and the
  PDF both draw from it, so the page on the screen is the page that comes out of the printer.
  `WorksheetTheme` holds the colours and the faces only.
- **Polyphony:** the resolver matches the longest dictionary phrase starting at each
  position and falls back to the character's most common reading. The phrase table is
  filtered to entries that genuinely change a character's reading; a difference in tone
  alone is not kept, because the worksheet shows each character's own reading rather
  than sandhi. 摸不着边 and 摸不着 are both in the table and disagree about 着, so they
  are the test that proves longest-match wins.
- **OCR:** Vision `VNRecognizeTextRequest`, `.accurate`, `zh-Hans` and `zh-Hant`,
  `minimumTextHeight = 0.01`. On-device, no network, no third-party service.
- **Appearance:** characters in `Kaiti SC` when the system has it, with a system
  fallback; pinyin under each character in the rounded face of the system, on the screen and in
  the PDF alike (`SFProRounded-Medium`, which the system falls back to as the rounded design of
  the system font). The page a text is read on is the
  warm `#FAF8F5`; the lines of the grid are the quiet green `#CCE0CC`; the PDF that is printed stays
  white. The pinyin of the reading column is black at 55%, so the character is what the eye lands on.
  No margin labels: no medial, no 介音.
- **The page is a sheet:** a page is drawn as wide and as tall as the paper it will be printed on,
  with rounded corners and a soft shadow, on a canvas that leaves room around it: 40 pt in a window
  600 pt wide or wider, and 16 pt in a narrower one (`WorksheetPagesView.canvasPadding`,
  `WorksheetPagesView.narrowCanvasPadding`).
  Every page is the whole sheet, read or written: the text sits at the top of the sheet and the
  room under it is paper, so a page looks like a page of a notebook and not like a strip of text.
  In `Turn pages` the sheet is fitted to the window, so the whole of it is seen; in `Scroll` it is
  fitted to the width and the pages run down one scroll.
- **How large a page is drawn:** `WorksheetFitting.scale(layout:room:canvas:showsGrid:fitsHeight:typeScale:)`
  is the one place that decides it. A page is fitted to the window; in `Scroll` a page to read is
  then drawn larger until the pinyin under each character is 11 pt, as far as the edges of the
  canvas allow (a worksheet is fitted whole, because its squares are written in, and so is a page
  that is turned to, because one page at a time is the whole sheet); and the page is drawn larger
  again for the reader's text size (`WorksheetTypeScale.multiplier(for:)`). None of this touches
  `WorksheetLayout.onPaper`: what comes out of the printer is the paper. A zoom the reader chose
  (`settings.zoom`) replaces all of it.
- **Turning pages:** a text of more than one page carries a bar under the page
  (`PageTurnBar`): where the reader is (`WorksheetSession.pagePosition`) and the two buttons that
  move through the text. The bar has a room of its own, so it never lies over the sheet, and it is
  shown in both modes: a swipe is not the only way to turn a page. The bar is at least 44 pt tall
  (`WorksheetTypeScale.barHeight(for:)`) and grows with the reader's text size, and its two buttons
  are hit in a square of 44 pt (`PageTurnBar.hitTarget`): a chevron is a small mark, and a small
  mark is a small thing to hit. On the Mac the pages are turned from the keyboard as well, with
  ⌥⌘← and ⌥⌘→ (Go ▸ Previous Page, Next Page), and not with ⌘← and ⌘→, which the system uses to
  change the keyboard layout of a reader who writes Chinese.
- **A page is never taller than the paper:** `WorksheetPaginator` cuts the text of a page into
  sheets. A sheet holds as many rows of the worksheet as fit on the paper, counting the room a
  heading takes, and as much of the reading column as fits beside them: whichever runs out first
  ends the sheet. A chapter that is longer than a sheet is therefore several sheets, in both
  modes, and the page on the screen is the page the printer makes. The reading column is wrapped by
  the layout itself (`WorksheetLayout.readingRows(of:)`), with unit sizes the view also draws to,
  so a sheet can be cut before it is drawn. A line that would end with one character standing
  alone is balanced.
- **The page being read:** in `Scroll` the page whose sheet the top of the canvas is inside is the
  page being read, so the window is named after what the reader is looking at and not after a page
  they have scrolled past; at the end of the text, where the last sheet is whole and in sight and
  cannot be put at the top of the canvas, the page being read is the last page. The canvas
  says which page is at its top through the frames of the sheets (`WorksheetPageTops.pageAtTop`)
  and the session follows it (`follow(_:)`); turning to a page asks the canvas to show it
  (`scrollRequest`, `scrollTarget`) from its top, and a page wider than the canvas from its leading
  edge (`WorksheetScrollAnchor`). A page asked for is asked for again until its sheet is at the
  top of the canvas
  (`WorksheetPageTops.isShown`) or the canvas has run out of text below; the canvas is scrolled
  only when it does not show the page (`WorksheetScrollAsk.shouldScroll`). A text that is chosen or
  typed replaces the canvas with a new one (`WorksheetSession.textGeneration`), which starts at the
  top of the text: the scroll of a canvas that is asked to show a page while its sheets are still
  being laid out can be left hundreds of points from the page. What the canvas knows about itself
  — the frames of the sheets, the ask in flight and the wait that follows the page at its top — is
  kept in `WorksheetCanvasLedger`, which is not state of the view: a view that is told something
  about itself is laid out again, and a canvas laid out again while it is being laid out can be
  left pages away from where it was. A sheet that has gone is not in the frames, and the frames of
  a canvas are not those of the canvas it replaced; a sheet whose page is still drawn is a sheet that
  has been laid out again — the canvas was laid out again, and a new sheet has taken its place — and
  its frame stays (`gone(_:of:stillDrawn:)`). The canvas is laid out in full: every page has
  a place of a known height (`WorksheetSheetStack`), and only the sheets from a room above the
  canvas to two rooms below it are drawn, so the canvas never estimates where a page is and a
  sheet it has stopped drawing does not leave a frame behind. What the canvas keeps is the run of
  pages it draws, and not the place it is at.
- **The zoom:** the page is fitted to the window until the reader zooms (`settings.zoom`, `nil` for
  fit). A zoom is the size of the page against the paper it is printed on, and the window does not
  hold it back: the page scrolls. View ▸ Zoom In (⌘=), Zoom Out (⌘−), Actual Size (⌘0), Zoom to Fit
  (⌘9).
- **The canvas:** in the light appearance the canvas is a shade darker than the paper
  (`WorksheetTheme.canvasLight`, `#E9E8E5`) on both platforms, so that the sheet stands out from it;
  in the dark appearance it is the system's under-page colour on the Mac and the system's grouped
  background on the phone.
- **What the app says:** every message says what happened, what to do about it, and, when
  something was refused, that the text on the page is unchanged. The words live in the model
  (`WorksheetSession`, `WorksheetEmptyState`), so that they are tested: a view cannot be asked what
  it says. The empty canvas names the controls that are on the screen of the platform it is on.
- **The field the reader types in:** the toolbar field of the Mac and the bar of the phone write
  through `WorksheetSession.type(_:)`, which lays the text out again. A text chosen from the
  library empties the field directly, so the field never holds text that is not the text on the
  page, and choosing a text never lays the typed text out again.
- **Testing the real app:** a debug-only harness (`Sources/HanziMac/SnapshotHarness.swift`, never
  in a Release build) is launched with `--hanzi-script <file>` and drives the real window: it sets
  the text, the settings and the size of the window, sends key equivalents the way a key press does
  (the app in front, the menu bar first, then the window) and says which menu items carry the key
  and whether each of them is offered, and writes a picture of the window, title bar and toolbar
  included. The picture is the window as the window server has it, which asks no permission of the
  reader; where the window server cannot be asked, the window draws itself. It is how the app is
  exercised when nobody is at the keyboard.
- **The reading column:** a unit is as wide as its character or as wide as its syllable, whichever
  is wider (`WorksheetLayout.readingUnitWidth(trailing:pinyin:)`), and the rows are cut by that
  width, so a long syllable is written at its size and not shrunk to fit under its character. The
  pinyin of the reading column is never under 11 pt on the paper
  (`WorksheetLayout.readingPinyinFontSize`); the pinyin under a square of the worksheet is never
  under 9 pt on the paper, which is as much as the narrowest square holds, and that floor scales
  with the sheet.
- **More contrast:** when the reader has asked the system for more contrast
  (`\.colorSchemeContrast`), the muted pinyin of the reading column is black at 78% and the grid a
  deeper green (`WorksheetTheme.readingPinyin(highContrast:)`, `WorksheetTheme.grid(highContrast:)`).
  The sheet does not change its look otherwise.
- **Names and words:** a text the reader typed is named by its first words, cut at twelve
  characters (`WorksheetSession.documentName`); the field writes through the `typedText` binding;
  the text of a page is copied as it was written (`Worksheet.plainText`, `WorksheetPasteboard`)
  from the menu of the sheet; a message the app shows is announced to a screen reader
  (`WorksheetAccessibility.announce(_:)`, `View.announcesStatus(_:)`); a page turn announces where
  the reader is; and the heading of a page is a header.
- **The page setup form:** it says `Read` and `Worksheet`, disables a control that would change
  nothing (tone colours with no pinyin), keeps what a setting does in the footer of its section,
  draws the character size as a labelled slider row with its value under the label
  (`CharacterSizeRow`), and has a `Cancel` that puts the settings back as they were when the sheet
  was opened.
- **The Mac:** the text field is the standard field of the system; `Page Setup` in the toolbar
  shows the inspector; the built-in texts are in the File menu as well as in the toolbar; the View
  menu is in title case; a text being read shows a progress indicator beside the words; and a drop
  on the window shows what may be dropped.
- **The phone and the tablet:** the navigation bar is the one the system draws; the page setup
  comes up at half height on a phone (`.medium` and `.large`, with a drag indicator) and as a sheet
  of its own on a tablet; the field has a clear button; the reading indicator is in the line that
  says what the app is doing; and the launch screen is the colour of the canvas
  (`LaunchBackground`).
- **Printing:** the Mac prints through the system print panel (PDFKit's
  `printOperation(for:scalingMode:autoRotate:)`), where the PDF menu saves the worksheet as a
  PDF. The operation always carries a print info of its own
  (`WorksheetPrinter.printInfo(for:)`): a copy of the system's, on the paper the worksheet was laid
  out for. An operation made with `nil` crashes inside PrintCore
  (`PJCSessionHasApplicationSetPrinter`) as the panel opens. There is no separate export button,
  because printing is the way a worksheet leaves the app. The phone has no print panel, so it
  shares the PDF instead.
- **Page setup:** the page setup is the inspector of the Mac (the `Page Setup` button of the
  toolbar) and the sheet of the phone and the tablet, and it is the one place the paper is chosen:
  A4, Letter, A5 or Legal. The system page layout panel is not used: the paper had two homes, and
  the panel could choose a paper the worksheet does not know.
- **The files a reader brings in:** `TextImporter` knows a file by its extension. A text file is
  taken as it is; a PDF is taken from the text it carries, and a scan is read as the pictures of its
  pages; a Word document is read with AppKit's own reader on the Mac; a picture is read with Vision.
  `WorksheetSession.open(file:)` is the one way in.
- **Platform conventions:** the Mac keeps its actions in the window toolbar and its commands in the
  menu bar, and the commands go into the menus the system owns (`CommandGroup` placements): a
  `CommandMenu` of the app's own would be a second File or a second View beside the real one. The
  pages are the exception, and they are turned from a `Go` menu, as they are in the apps that show
  a document page by page: no menu of the system has a place for them, and a `Go` menu is not a
  second File or a second View. ⌘, opens the `Settings` scene, as it does in every Mac app, and it
  holds what the page itself does not decide. The phone fills the screen with the worksheet and keeps
  the input in a bar at the bottom. Both show a `ContentUnavailableView` when there is no worksheet
  yet, and the page setup is the same form on both.
- **What the commands may offer:** no item of the menu bar is gated, and that is deliberate. The
  menus are built once, when the app starts with nothing on the page, and their items are not built
  again when the text changes: an item that was disabled then stays disabled, and AppKit matches the
  key equivalent of an item that is disabled and does nothing with it. A gate read from the text
  would leave the keys that turn the pages and Print dead for as long as the app runs, and nothing
  in the app can put them right. The commands act when they are asked and do nothing when there is
  nothing to do; the controls of the window are laid out again whenever the text changes, and they
  are the ones that say what can be done: the chevrons of the bar that turns the pages disable
  themselves at the ends of the text, and the `Print` button of the toolbar reads
  `CommandAvailability` (the pages, the page being read, the pinyin and the zoom; the ends and the
  step of the zoom are `WorksheetZoom`).
- **Versioning:** the fleet convention. An `Inject Git Version` build phase writes
  `CFBundleShortVersionString` (commit date as `YYYY.M.D`), `CFBundleVersion`
  (`YYYYMMDDNN`, NN counting commits on that date) and `GitCommit` (short hash) into
  the built Info.plist, and only when a value changed. An unconditional write breaks
  the CodeSign seal and launchd then refuses to spawn the app with RBS error 163.
- **Signing:** `DEVELOPMENT_TEAM` comes from `Config/Signing.xcconfig`, which
  includes the gitignored `Config/Local.xcconfig` symlink to
  `/Users/vds/Config/Local.xcconfig`. Never commit a team ID into the project file.
- **Testing:** Swift Testing (`@Suite`, `@Test`, `#expect`), no `ObservableObject`.
  Tests are written phase by phase, not up front: write the failing test for the phase,
  watch it fail for the right reason, implement, watch it go green, then commit. Every
  behavioural claim needs a mutation check — break the implementation on purpose and
  confirm the suite catches it. A test that cannot fail is not a test.
  A round on the Air keeps the display of that machine awake (`caffeinate -d -u -t N`):
  the display sleeps after ten minutes, and the window server then gives back a blank
  white frame for a picture of a Mac window. A check that only counts how a picture was
  taken passes on such a frame, so a picture is also checked for not being blank, and two
  pictures of different states must differ.
- **Committing:** the message of a commit is written to a new file in `/tmp` for that
  commit, and the commit is made with `git commit -F` and that file, once. A message file
  that was used before describes another commit: `37bb3fb` carries the message of `f8ff42e`
  for that reason, and the files of `37bb3fb` are right. The message says what the commit
  changes.
