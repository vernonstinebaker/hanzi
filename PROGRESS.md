# PROGRESS.md

What has been done on the unattended run that began on 26 December 2026, what is next, and what
is known to be wrong. `PLAN.md` is the task tracker; this file is the running log.

## Preflight (26 December 2026)

| Check | Result |
| --- | --- |
| Xcode | 27.3 (27C47), command-line tools selected at `/Applications/Xcode.app/Contents/Developer` |
| Swift | 6.4.4 (swiftlang-6.4.4.3.6), target `arm64-apple-macosx27.4.0` |
| macOS | 27.4 on Apple M4 Pro, display online (DELL U3425WE, 3440 × 1440) |
| Disk | 445 GiB free on `/`, 1.0 TiB free on `/Volumes/EnvoyUltra` |
| `swift test` | 154 tests in 15 suites, green |
| macOS `xcodebuild` (Debug) | **BUILD SUCCEEDED**, 0 compiler warnings |
| iOS `xcodebuild` (Debug, iPhone 18 Pro Max) | **BUILD SUCCEEDED**, 0 compiler warnings (one Xcode tool note from `appintentsmetadataprocessor`, which is not a compiler warning) |
| Simulators | iOS 27.3 only. No iPhone 17 Pro Max and no iOS 26.0 runtime: the newest are **iPhone 18 Pro Max** and **iPad Pro 13-inch (M5)**, both on iOS 27.3 |
| Screenshot capture | `screencapture` worked at 11:26 and was refused by 14:14 (`The user declined TCCs for application, window, display capture`). Mac pictures now come from the in-app harness, which draws the window itself; `xcrun simctl io booted screenshot` still works on the Simulator |
| `gt` / `gh` | both installed; `gh` authenticated as `vernonstinebaker` |
| Gitea push mirror | present, `sync_on_commit: true`, interval 30m, `last_error` empty, last update 26 Dec 11:05 |
| App icons | **missing**. Both `AppIcon.appiconset`s carry a `Contents.json` with no image files, so both apps ship with the default icon |
| Repo | `main` at `678a888`, working tree clean, remotes `orangepi` and `github` |

## Audit findings

See [ISSUES.md](ISSUES.md) for the list with numbers; the fixes are phased in `PLAN.md`.

## Where things are

- Source of truth: `git@orangepi:vds/hanzi.git` (`main`).
- GitHub `vernonstinebaker/hanzi` is a Gitea push mirror: never push to it directly.
- The app is built into `.build/xcode` (macOS) and `.build/xcode-ios` (Simulator).
- The rounds in the real apps run on `vdsmacbookair`, not on this Mac: the user asked that
  nothing take over the screen of the machine they are working on. Nothing of the run is
  left open on this Mac (no app, no Simulator, no booted device).

## Round 1, started here and finished on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| Mac, screens and states | 16 pictures of the real window: reading, worksheet, tone colours, no pinyin, no grid lines, 32 pt and 80 pt characters, Letter, A5 paged, zoom in, actual size, zoom to fit, no inspector, dark appearance, dark worksheet with tone colours. Every state was read back from the app as well |
| Mac, CPU and memory | No crash. At most 90% of one core while the Dao De Jing was laid out again at 80 pt on Letter (262 sheets), and 204 MB |
| Found | The inspector's character-size readout went stale (issue 23), and a picture could be drawn before the window was in front (issue 24). Both fixed |
| Moved | The break-it cases, the persistence check and everything after them run on the MacBook Air |
## The worksheet settings that were dead, and the icon (26 December 2026)

| Step | Result |
| --- | --- |
| Tone colours | The practice worksheet and the PDF now colour the pinyin by its tone when the reader asks. The colours live in `WorksheetTheme.tone(_:otherwise:)`, so the reading column, the worksheet and the paper agree |
| Show pinyin | The setting now also governs the practice worksheet and the PDF. The room for the pinyin is kept when it is not written, so no row moves and no sheet is cut differently |
| Accessibility | A character, the punctuation written with it, its pinyin and the name of its tone are said as one thing; the pinyin and punctuation drawn beside a square are hidden from a screen reader, so nothing is said twice |
| Motion | A page turn on the Mac is a short cross-fade; `WorksheetMotion.pageTurn(reduceMotion:)` takes it away when the reader has asked the system for less motion |
| Dead code | `PageNavigator`, its tests and its project entry are gone; `WorksheetCellView.isPractice` is gone |
| Zoom on iOS | A Zoom section in Page Setup: smaller, larger, and fit to the window. There is no pinch gesture: it would fight the swipe that turns the page |
| `UIRequiredDeviceCapabilities` | `arm64`, not `armv7` |
| The icon | Three directions were rendered and looked at (docs/icon-directions/); the single 田字格 square with 天 was chosen. iOS carries the full-bleed 1024 master; macOS carries the same artwork as a rounded sheet with transparent corners at 83% of its canvas, which is what a real Mac icon occupies (Calculator measures 83.6%) |
| The icon, checked | The icon the system shows for the built Mac app was read back and measured: 83.8% of the canvas, transparent corners, the character legible |
| `DESIGN.md` | Written: the sheet, the colours, the type, the two faces, motion, accessibility and the icon |
| Tests | `swift test` 177 green in 18 suites |
| Mutation checks | Nine, all caught: the row ignoring tone colours, the row always writing the pinyin, the PDF ignoring tone colours, the PDF always writing the pinyin, the label dropping the tone, the label dropping the punctuation, motion never reduced, motion always reduced, and the theme never colouring a tone |
| Found on the way | The pixel helper of the rendering tests mixed points and pixels, so several of its assertions were passing for the wrong reason; it now measures what it says. The PDF ink helper counted rows from the wrong end; that is fixed too |


## Import error states and the camera (26 December 2026)

| Step | Result |
| --- | --- |
| Import error states | A file with no Chinese in it is refused and the text already on the page is left alone; a picture with no Chinese does the same. A text file is decoded as UTF-8, then UTF-16 with a byte order mark, then GB18030; empty data and data with a NUL in it are refused as not text. A picture is no longer read as text. Word types are left out of the open panel on iOS. Every failure has a message of its own |
| Camera on iOS | `CameraAuthorization` asks before the camera is opened. A refusal is answered with an alert that opens Settings; a device with no camera says so in the status line. The camera button has an accessibility label |
| Phone harness | `MobileSnapshotHarness` drives the phone app with the same step language as the Mac one, writes its pictures into the app's Documents/`hanzi-shots` and leaves a `done` marker |
| Tests | `swift test` 173 green in 17 suites; macOS `xcodebuild test` 166 green in 16 suites; iOS `xcodebuild test` 159 green in 15 suites |
| Mutation checks | UTF-8-only decoding, the no-Chinese check and the NUL check each broken in turn: all three caught |
| Found on the way | `ReadingLayoutTests.swift` was never registered in either Xcode test target, which is why the Xcode targets ran seven fewer tests than `swift test` (issue 22) |
| Seen working | On the Simulator (iPhone 18 Pro Max): first launch and the Dao De Jing in reading mode, with the state log read back from the running app |

