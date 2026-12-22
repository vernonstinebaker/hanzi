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

- Current phase: `Phase 3` (shared SwiftUI worksheet)
- Current objective: The shared views draw the reference worksheet: the 田字格 cell, the pinyin above the character, the group label in the left margin, and the page of practice rows.
- Next recommended action: Write the failing tests for the worksheet views, then implement them in `HanziCore`.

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

Phase status: `[ ]` not started

- [ ] 田字格 cell with the dashed cross
- [ ] Pinyin above each character, character in `Kaiti SC`
- [ ] Group label in the left margin
- [ ] Page layout with the group rows

## Phase 4. OCR

Phase status: `[ ]` not started

- [ ] Vision request with zh-Hans and zh-Hant
- [ ] Tests for the recogniser's configuration and result mapping

## Phase 5. macOS app

Phase status: `[ ]` not started

- [ ] Drag and drop an image
- [ ] Import a file, paste text
- [ ] Type Chinese text directly
- [ ] Export a printable PDF

## Phase 6. iOS and iPadOS app

Phase status: `[ ]` not started

- [ ] Camera capture
- [ ] Photo library picker
- [ ] Same worksheet view as the Mac

## Phase 7. Build and test on both platforms

Phase status: `[ ]` not started

- [ ] `swift test` green
- [ ] `xcodebuild test` green on macOS and on the iOS simulator
- [ ] Release builds of both apps

## Phase 8. Hosting

Phase status: `[ ]` not started

- [ ] `git init` on `main`
- [ ] Gitea repository on orangepi:3000 created with `gt`
- [ ] GitHub mirror created with `gh`
- [ ] Both remotes pushed
