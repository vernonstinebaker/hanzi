# PLAN.md

Hanzi implementation plan.

Status legend:
- `[ ]` not started
- `[~]` in progress
- `[x]` completed
- `[!]` blocked

Working rules:
- Keep this file current at the end of every meaningful work session.
- When a phase changes state, update both the phase header and the specific checklist items.
- If work is interrupted, resume from the first unchecked item in the first non-completed phase.
- Each phase follows TDD: failing test first, then implementation, then green, then commit.

Source of truth for settled decisions: [AGENTS.md](AGENTS.md).

## Snapshot

- Current phase: `Phase 21` (the design revised against Apple's Human Interface Guidelines and
  current SwiftUI practice)
- Current objective: take the design queues of outstanding Mac, iPhone and iPad apps into Hanzi:
  what four audits against the HIG and the SwiftUI guidance found, revised in `DESIGN.md` first,
  then in tests, then in the code, then seen in the real apps on the Air.
- Next recommended action: round 14 on the Air (Mac, phone, tablet, with app-level mutations),
  then the write-up, the mirror and the portfolio. After that a person picks up
  [NEEDS_HUMAN.md](NEEDS_HUMAN.md): the camera, the photo library, the open panel, printing, a
  finger on the keys and on the screen, VoiceOver, Reduce Motion, pinch to zoom, and signing a
  build.

## Deliverables

- SwiftPM library `HanziCore` with the pinyin engine, the worksheet model, OCR, and the shared SwiftUI views
- macOS app `HanziMac`: drop an image or text in, get a worksheet, export it as PDF
- iOS and iPadOS app `HanziMobile`: photograph a page of Chinese, get the same worksheet
- `AGENTS.md` and this plan

## Constraints

- No third-party dependencies
- No network calls; OCR is on-device
- Shared code stays in `HanziCore`; the two apps stay thin
- The reference worksheet groups by 介音 and puts eight characters on a row
- Tests bite: every behavioural rule gets a mutation check

## Phase 20. The app finished and published

Phase status: `[~]` in progress

- [x] Preflight and audit; `PROGRESS.md`, `DECISIONS.md`, `ISSUES.md`
- [x] A page is a sheet of paper however long the text is: the paginator cuts the rows to what
      fits, counts the room a heading takes, and the PDF writes a page for every sheet
- [x] Print and Share write the whole document
- [x] The page being read is the page at the top of the scroll
- [x] A text chosen from the library empties the field the reader types in
- [x] The pinyin is written in the rounded face of the system, on the screen and in the PDF
- [x] A line does not end with one character standing alone
- [x] A debug-only harness drives the real window, its menu bar and its shortcuts
- [x] Import error states: no Chinese in a file, an encoding that is not UTF-8, a file that is
      not text at all, and Word documents on iOS
- [x] The camera asks for permission, explains why, and says what to do when it is refused
- [x] A debug-only harness drives the phone app on the Simulator
- [x] Tone colours in the practice worksheet and in the PDF, accessibility labels, dead code
      removed, and every test file registered in the Xcode test targets
- [x] `DESIGN.md` and a custom app icon on both targets
- [~] Five rounds of tests in the real apps, with screenshots in `docs/screenshots/`
      - [x] Round 1, Mac: the screens, the break-it cases and persistence, run on the MacBook Air
      - [x] Round 1, phone and tablet: the screens and states, the break-it cases and the
            tablet, on the Air, taken again on a freshly booted Simulator
      - [x] Round 2, Mac, phone and tablet: a PDF with a text layer, a scanned PDF, a picture
            of Chinese, zoom, and a paged worksheet
      - [x] Round 3, Mac and phone: a long line, a poem, mixed text, the inspector, the menu bar,
            a small window and the largest accessibility text size
      - [x] Round 4, Mac, phone and tablet: the fix of issue 31 seen in the apps
      - [x] Round 5, Mac, phone, phone at the largest text size and tablet: issues 44 to 48, 15 tests,
            16 mutations caught, `swift test` 242 green in 18 suites
      - [x] Round 6, the same four: issues 49 to 51, 5 tests, 13 mutations caught, `swift test` 247
            green in 18 suites, the window check passing on the Air
      - [x] Round 7, the same four: issues 52 to 55, 9 tests, 12 mutations caught, `swift test` 256
            green in 18 suites
      - [x] Round 8, the same four: issues 56 and 57, 17 tests, 16 mutations caught, `swift test` 273
            green in 18 suites
      - [x] Round 9, the same four: issues 58 and 59, 5 tests, 12 mutations caught; the tablet
            showed a text that had just been chosen from page 8 of 151
      - [x] Round 10, the same four: the end of the text is known when the last sheet is in sight
            (issue 58); the tablet still showed page 8, and at the end of a text a message took
            the reader from page 151 to page 147
      - [x] Round 11, the same four: what the canvas knows about itself is kept in a ledger that
            is not state of the view (issue 62), 8 tests, 11 mutations caught; the phone was
            fixed and the tablet was not
      - [x] Round 12, the same four: the canvas is laid out in full and only the sheets near the
            reader are drawn (issues 63 and 64), 10 tests, 19 of 20 mutations caught; the tablet
            passes the load, jump and back checks, `lazy` is caught in the app and `noheight` is
            not
      - [x] Round 13, the same four: every page is a whole sheet of paper, at the reader's request;
            5 tests failing first, 12 of 12 mutations caught in the library; the phone and the tablet
            pass every check and the Mac landed on page 2 after two texts had been typed (issue 66,
            fixed and run again: every check of the three devices passes), `swift test` 302 green in
            18 suites
      - [x] Two reviews with fresh eyes, and what they find fixed: 12 issues (32 to 43), 31 tests,
            20 mutations caught, `swift test` 227 green in 18 suites
- [x] Installed on a real phone: `vdsiPhone` (iPhone 18 Pro Max, iOS 27.4), a development-signed
      Debug build from `cf51018`; the app launches, loads the Dao De Jing, turns to the last page
      and back
- [x] Pushed to Gitea with the GitHub mirror verified, and Hanzi published to the portfolio:
      `f8ff42e` on `orangepi` and on GitHub (`last_error` empty), and the portfolio at `5267c4c`
      with the Pages build of that commit green

## Phase 21. The design revised against Apple's guidelines

Phase status: `[~]` in progress

- [x] The HIG text pulled from Apple's own pages (173 pages) and four audits run against it: the
      Mac chrome, the phone and the tablet, the shared design system, and SwiftUI practice
- [x] `DESIGN.md` revised first: the page bar is at least 44 pt, the Increase Contrast variants,
      the pinyin never under 11 pt, a syllable written at its size, 44 pt targets, the heading and
      the page turns announced, the text of a page copied from its menu, `Page setup` in the
      toolbar, and `Read`/`Worksheet` in the page setup
- [x] The reading layout: the pinyin of the reading column is never under 11 pt on the paper, a
      unit is as wide as its syllable, and the rows are cut by that width
- [x] The worksheet is raised like a page to read, follows the reader's text size, and its pinyin
      scales with the sheet
- [x] The page bar is 44 pt and grows with the text size; its buttons are 44 pt squares
- [x] Increase Contrast: the muted pinyin is black at 78% and the grid a deeper green
- [x] The page setup disables what changes nothing, keeps its explanation in the section footer,
      draws the character size as a labelled slider row, and has a `Cancel` that puts the settings
      back
- [x] A typed text is named by its first words; the field is bound to the model; the third empty
      state says what to do next and the empty canvas offers to do it; the text of a page is copied
      as it was written
- [x] The Mac: the standard field, one home for paper, `Page Setup` in the toolbar, `Texts` in the
      File menu, title case in the View menu, a progress indicator while a text is read, and a
      drop indicator that says what may be dropped
- [x] The phone and the tablet: the system navigation bar, the page setup at half height on a
      phone, a clear button, the reading indicator in the status line, 44 pt targets, the launch
      screen in the colour of the canvas, and a PDF written when it is shared
- [x] 15 tests written first and failing for the right reasons (one of them runs only on the phone
      and the tablet); `swift test` 316 green in 18 suites; 19 of 19 mutations caught
- [x] The keys that turn the pages were dead: the Go menu was built when the app started with
      nothing on the page, and an item that was disabled then stayed disabled, so ⌥⌘← and ⌥⌘→
      matched their items and did nothing, and Print… was disabled for as long as a text was open.
      Gating the items from the state of the window (`focusedSceneValue`, read by the commands
      with `@FocusedValue`) was tried and did not work either: the items of the menu bar are not
      built again when the text changes. No item of the menu bar is gated now, and
      `CommandAvailability` (with the ends and the step of the zoom in `WorksheetZoom`) serves the
      controls of the window. 5 tests, and 18 of 18 mutations caught; `swift test` 322 green in 18
      suites
- [x] Round 14 on the Air: Mac, phone and tablet, with app-level mutations (8 of 8 caught)
- [x] `ISSUES.md`, `PROGRESS.md`, `DECISIONS.md` and `AGENTS.md` written; the pictures copied
- [ ] Pushed, the mirror verified, the portfolio updated

## Phase 0. Repository scaffold

Phase status: `[x]` completed

- [x] SwiftPM package with library `HanziCore` and test target `HanziCoreTests`
- [x] JSON `project.xcproj` with `HanziMac`, `HanziMobile`, and both test bundles
- [x] Shared schemes `Hanzi` and `Hanzi-iOS`
- [x] `Inject Git Version` build phase on both app targets
- [x] `Config/Signing.xcconfig`, gitignored `Config/Local.xcconfig` symlink, committed example
- [x] `AGENTS.md`, `PLAN.md`, `README.md`, MIT `LICENSE`
- [x] `swift test` green, macOS build green, iOS simulator build green

## Phase 1. Pinyin engine

Phase status: `[x]` completed

- [x] Decompose a written syllable into initial, final, medial, and tone
- [x] Handle y and w as zero initials, j q x plus u as ü, and the clipped finals iu ui un
- [x] Load the embedded table: 1,493 syllables, 20,924 characters, 3,473 phrases
- [x] Resolve polyphonic characters from the surrounding phrase, longest match first
- [x] Fall back to the most common reading outside a known phrase
- [x] 21 tests green
- [x] Mutation checks: group always i, clipped final not expanded, tone always 1, phrase
      section dropped, shortest phrase wins — all caught

## Phase 2. Worksheet model

Phase status: `[x]` completed

- [x] Grouping by 介音, with a group of its own for a final that has no medial
- [x] Eight characters on a row, and a short last row when they do not fill it
- [x] The reference worksheet reproduced exactly, its characters and its pinyin
- [x] A source-order worksheet that keeps the order of the text
- [x] Row identities unique across the whole worksheet
- [x] 37 tests green on macOS and on the iOS simulator
- [x] Mutation checks: every group reported as i, seven on a row, the groups in
      reverse order, the plain group dropped, row identities restarting in each
      group, the source-order sheet labelled, the short last row dropped, the
      pinyin written without its tone — all caught

## Phase 3. Shared SwiftUI worksheet

Phase status: `[x]` completed

- [x] 田字格 cell with the border and the dashed cross
- [x] Pinyin above each character, written in a handwriting face
- [x] The character in the brush face of a Chinese writing book
- [x] The medial written in the left margin on the pinyin line, and the caption 介音 beside the characters
- [x] Tests that rasterise the views and read the pixels, so the drawing itself is checked
- [x] 49 tests green on macOS, 48 on the iOS simulator
- [x] Mutation checks: the cross removed, the border removed, the pinyin emptied, the medial in black, the caption removed, the caption reworded, the character in white, the grid painted blue — all caught

## Phase 4. OCR

Phase status: `[x]` completed

- [x] Vision request with zh-Hans and zh-Hant, on device, no network
- [x] Chinese read out of a picture, in Simplified and Traditional Chinese
- [x] Small characters on a page are read, and each line is read on its own
- [x] Only the Chinese characters are kept: the pinyin Vision reads as well, and the spaces it leaves between the characters of a grid, are dropped
- [x] The punctuation and the lines of a picture are kept, so the text is written out as it was written
- [x] 56 tests green on macOS, 55 on the iOS simulator
- [x] Mutation checks: the pinyin and spaces kept, every character taken as Chinese, no character taken as Chinese — all caught

## Phase 5. macOS app

Phase status: `[x]` completed

- [x] Type Chinese text directly, and paste it
- [x] Drop an image on the window, or import one
- [x] Export a printable PDF, drawn with Core Graphics so it stays sharp
- [x] The window's model lives in the library, so the phone app does the same
- [x] 66 tests green on macOS, 65 on the iOS simulator
- [x] Mutation checks: the page written on Letter, the label left out, the grid left out, the session forgetting what it read — all caught

## Phase 6. iOS and iPadOS app

Phase status: `[x]` completed

- [x] Camera capture of a page of Chinese
- [x] Photo library picker
- [x] The same worksheet view as the Mac, and the PDF shared out of the app
- [x] Builds and tests on the iOS simulator

## Phase 7. Build and test on both platforms

Phase status: `[x]` completed

- [x] `swift test` green
- [x] `xcodebuild test` green on macOS and on the iOS simulator
- [x] Release builds of both apps
- [x] Version stamp written into both release bundles, and both seals verified

## Phase 8. Hosting

Phase status: `[x]` completed

- [x] `git init` on `main`
- [x] Gitea repository `vds/hanzi` on orangepi:3000 created with `gt`, private
- [x] GitHub repository `vernonstinebaker/hanzi` created with `gh`, public
- [x] Both remotes pushed, over SSH
- [x] Gitea push mirror onto GitHub, syncing on every commit, with no error

## Phase 9. The worksheet layout

Phase status: `[x]` completed

- [x] The pinyin is written under the characters, not over them
- [x] The margin labels are gone: no medial, no 介音
- [x] The grid starts at the left of the page, with no margin column
- [x] Room is always left for the pinyin between two rows of cells
- [x] The PDF is laid out the same way as the screen
- [x] 65 tests green on macOS and on the iOS simulator
- [x] Mutation checks: the pinyin put back over the character, the pinyin removed, the margin label
      restored, the pinyin moved over the character in the PDF, the grid drawn in red — all caught
- [x] The characters keep the order of the text they are written from: nothing is moved to another
      row to group it by its medial
- [x] The punctuation is written with the characters, and a line of the text starts a new row
- [x] No empty square is left on the sheet: a row is only as long as the text in it, and there are no
      blank rows of practice squares at the end

## Phase 10. Page setup and settings

Phase status: `[x]` completed

- [x] A choice of paper — A4, Letter, A5, Legal — with the grid fitted to it
- [x] The grid lines can be hidden
- [x] The character size can be changed, and the grid and the flow follow it
- [x] The settings are remembered
- [x] The screen draws the page of the paper it is printed on, and the PDF draws the same page
- [x] 101 tests green on macOS and on the iOS simulator
- [x] Mutation checks: the characters grouped by the medial again, the grid always eight cells, the
      grid lines drawn with them turned off, the page always A4, the page never drawn smaller —
      all caught

## Phase 11. Printing

Phase status: `[x]` completed

- [x] The worksheet is printed through the system print panel, which saves a PDF
- [x] The separate Save PDF button is gone
- [x] File ▸ Print… (⌘P) prints the worksheet
- [x] 68 tests green on macOS and on the iOS simulator
- [x] Mutation checks: the print panel not shown, an empty worksheet printed — all caught

## Phase 12. Paging and navigation

Phase status: `[x]` completed

- [x] A continuous scroll through the pages, with a line between them
- [x] Page-by-page navigation, with the arrow keys, a swipe, or a two finger swipe
- [x] The choice between scrolling and paging is remembered
- [x] A page that is turned past the end of the text stays at the end

## Phase 13. The text library

Phase status: `[x]` completed

- [x] The Dao De Jing is fetched, in simplified Chinese, one chapter at a time
- [x] Each chapter is a page of its own
- [x] A text can be imported from a file

## Phase 14. The conventions of the platforms

Phase status: `[x]` completed

- [x] The Mac window puts its actions in the toolbar, and the menus carry Open, Page Setup, Print,
      and Settings
- [x] The phone app fills the screen with the worksheet and keeps the input in a bar at the bottom
- [x] Both apps show an empty state that says what to do next
- [x] The page setup is a form, the same on both platforms
- [x] The views follow Apple's SwiftUI guidance: a stable identity for every row, a view type for
      every section, and bindings made from key paths

## Phase 16. The reading app

Phase status: `[x]` completed

- [x] The text is read as a page: the characters on their own, the pinyin under each, no squares
- [x] The practice worksheet is a mode the reader turns on, not the way the app shows a text
- [x] A comma or a full stop is written with the character before it: no square of its own, no room
      kept for a pinyin it does not have, and never alone at the start of a row
- [x] The page is the warm off-white of a book, and the lines of a paragraph are further apart than
      a character and its own pinyin
- [x] The Mac keeps the text field in the toolbar, its actions on the trailing side, and the display
      settings in an inspector; the phone keeps the input in a bar at the bottom and the settings in
      a sheet
- [x] The pinyin is muted, or coloured by its tone when the reader asks for it
- [x] 124 tests green; mutation checks on the punctuation and the reading layout

## Phase 17. The sheet of paper

Phase status: `[x]` completed

- [x] The page is a sheet of the paper that was chosen: as tall as the paper, with rounded corners
      and a soft shadow, floating on a canvas with room around it
- [x] A page that is turned to is fitted to the window, so that the whole sheet is seen
- [x] The window is named after the text and the page (道德经 · 第1章), not after the settings
- [x] The inspector is the native one and opaque, with room in it; the worksheet section is only
      there when the squares are on
- [x] The paper is `#FAF8F5`, the lines of the grid are quieter, the rows have more room between
      them, and the heading of a page is bigger and starts where the first square starts
- [x] The reading column sets its clauses off, mutes the pinyin to black at 55%, and opens its lines
- [x] The shadow belongs to the sheet and not to the text written on it; a page with no heading of
      its own still starts below the margin, and a short row starts at the left margin
- [x] 138 tests green with `swift test`, 127 of them on the iOS simulator; mutation checks on the row
      gap, the fit, the clause spacing, the line spacing, the paper, the grid, the pinyin, the sheet,
      the corners, the margins, and the name of the window

## Phase 15. The sheet as it should be written

Phase status: `[x]` completed

- [x] The punctuation is written with the characters
- [x] A line of the text starts a new row
- [x] A picture is read in the order it was written, with its punctuation and its lines
- [x] No empty square is left on the sheet, and there are no blank rows at the end
- [x] 113 tests green on macOS and on the iOS simulator
- [x] Mutation checks: the punctuation dropped, the lines ignored, the rows never cut to the width,
      the row padded with empty cells, the picture grouped by the medial again, the text of a picture
      taken from the grouped worksheet, the punctuation of a picture dropped — all caught

## Phase 18. Printing that does not crash

Phase status: `[x]` completed

- [x] The print panel no longer crashes: the print operation is made with a print info of its own,
      a copy of the system's on the paper the worksheet was laid out for
- [x] The crash was inside PrintCore (`PJCSessionHasApplicationSetPrinter`, `EXC_BAD_ACCESS` at
      0x148) as the print panel loaded its window, and only when the operation was made with `nil`
      for its print info: not the debug dylib, not the sandbox, not the printers
- [x] Found with a probe app that links `HanziCore` and prints a real worksheet: the old path
      crashes every time, the new path opens the panel on A4 and on Letter, and a save job writes
      whole pages of the paper that was chosen
- [x] 142 tests green with `swift test`; mutation checks on the print info passed as `nil`, on the
      paper left as the system's, and on the shared print info handed out — all caught
- [x] Checked in the Mac app itself: ⌘P opens the panel, and the app stays up

## Phase 19. The Mac app the way a Mac app is

Phase status: `[x]` completed

- [x] The commands go into the menus the system owns: one File, one View, in the order a Mac app
      puts them (a `CommandMenu` of the app's own had made a second View and moved File after it)
- [x] ⌘, opens a Settings window, which holds the page-turn preference that was in the inspector
- [x] Page Setup… shows the system page layout panel, and the worksheet is laid out on the paper
      chosen there; the panel was checked with the probe app that found the print crash
- [x] View ▸ Zoom In (⌘=), Zoom Out (⌘−), Actual Size (⌘0) and Zoom to Fit (⌘9); the page is fitted
      to the window until the reader zooms
- [x] A PDF, a Word document, a text file and a picture all open through `WorksheetSession.open(file:)`;
      a scanned PDF is read as the pictures of its pages
- [x] The text field is a plain toolbar field, the canvas is a shade darker than the paper, and a
      page to read is only as tall as the text on it
- [x] 154 tests green with `swift test`, 147 on the Mac and 138 on the iOS simulator; mutation
      checks on the zoom, the zoom limit, the reading card, the kind of a file and the canvas
