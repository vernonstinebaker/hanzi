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
  fallback; pinyin under each character in a rounded system face. Grid green
  `#C8DACA`, white page. No margin labels: no medial, no 介音.
- **Printing:** the Mac prints through the system print panel (PDFKit's
  `printOperation(for:scalingMode:autoRotate:)`), where the PDF menu saves the worksheet as a
  PDF. There is no separate export button, because printing is the way a worksheet leaves the
  app. The phone has no print panel, so it shares the PDF instead.
- **Platform conventions:** the Mac keeps its actions in the window toolbar and its commands in
  the menu bar (Open, Page Setup…, Print…, Settings…). The phone fills the screen with the
  worksheet and keeps the input in a bar at the bottom. Both show a `ContentUnavailableView`
  when there is no worksheet yet, and the page setup is the same form on both.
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
