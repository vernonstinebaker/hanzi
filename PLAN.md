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

- Current phase: `Phase 10` (page setup and settings)
- Current objective: The worksheet is laid out the way the printed sheet should be: pinyin under the
  characters, no margin labels, and a page setup that fits the paper it is printed on.
- Next recommended action: Give the worksheet a paper size, a grid that follows it, and settings for the
  grid lines and the character size.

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

## Phase 10. Page setup and settings

Phase status: `[ ]` not started

- [ ] A choice of paper, with the grid fitted to it
- [ ] The grid lines can be hidden
- [ ] The character size can be changed, and the grid and the flow follow it
- [ ] The settings are remembered

## Phase 11. Printing

Phase status: `[x]` completed

- [x] The worksheet is printed through the system print panel, which saves a PDF
- [x] The separate Save PDF button is gone
- [x] File ▸ Print… (⌘P) prints the worksheet
- [x] 68 tests green on macOS and on the iOS simulator
- [x] Mutation checks: the print panel not shown, an empty worksheet printed — all caught

## Phase 12. Paging and navigation

Phase status: `[ ]` not started

- [ ] A continuous scroll through the pages, with a line between them
- [ ] Page-by-page navigation, with the arrow keys, a swipe, or a two finger swipe
- [ ] The choice between scrolling and paging is remembered

## Phase 13. The text library

Phase status: `[ ]` not started

- [ ] The Dao De Jing is fetched, in simplified Chinese, one chapter at a time
- [ ] Each chapter is a page of its own
- [ ] A text can be imported from a file
