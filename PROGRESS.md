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

## Round 1, first on this Mac and then redone on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| First attempt, on this Mac | 16 pictures of the real window. Two things were wrong: the inspector's character-size readout went stale (issue 23), and a picture could be drawn before the window was in front (issue 24). Both fixed, and the round was then moved to the Air at the user's request |
| Driving the Air | An SSH login lands in launchd's `Background` domain, where nothing can draw. Every job that needs a window runs in the console user's Aqua session, through a throwaway LaunchAgent in `gui/501` that is removed when the job ends |
| Starting the app | The binary is started directly, not with `open -a`. An app started by `open` from a launchd job never becomes the active application: its window is drawn as one that is not in use, and SwiftUI put off the changes that reshape the window, so the inspector did not close and the picture of it was the picture before. Started directly, the same app is active and every step lands |
| Mac, screens and states | 16 pictures of the real window with the window in front: reading, worksheet, tone colours, no pinyin, no grid lines, 32 pt and 80 pt characters, Letter, A5 paged, zoom in, actual size, zoom to fit, no inspector, dark appearance, dark worksheet with tone colours. Every state was read back from the app as well |
| Mac, break-it | 15 pictures: empty text, English and emoji, punctuation only, a file with no Chinese, an empty file, a file that is not a picture, a PDF that cannot be read, GB18030, UTF-16, a text of 134 pages, a page beyond the end, a tiny window, a huge window, and rapid switching. No crash; 91.6% of one core and 256 MB at most |
| Mac, persistence | The settings of one launch were the settings of the next (Letter, 48 pt, practice worksheet, pinyin, tone colours, turn pages) |
| Found | The status after reading a file says "Read 1 pages", and after a picture with one character "Read 1 characters" (issue 25) |
| Phone, screens and states | 13 pictures on the iPhone 17 Pro Max (iOS 26.5): first launch, the Dao De Jing in reading mode, the practice worksheet, tone colours, no pinyin, no grid lines, 32 pt and 80 pt characters, Letter, A5 with page turning, Page Setup, dark appearance, and the camera permission prompt. Every state was read back from the app as well |
| Phone, break-it | 16 pictures: empty text, English and emoji, punctuation only, a file with no Chinese, an empty file, a file that is not a picture, a PDF that cannot be read, GB18030, UTF-16, a page beyond the end, a page before the start, a text of 115 pages, a late page of it, Page Setup over it, rapid switching, and the camera prompt. No crash |
| Tablet | 8 pictures on the iPad Pro 13-inch (M5): first launch, reading, the practice worksheet, tone colours, 32 pt characters, Page Setup as a card over the page, dark appearance, and the camera prompt |
| The break-it set, taken again | The first run of the break-it set had the camera permission prompt of the run before it on screen from its first picture to its last. Every phone round now starts on a Simulator that has been shut down and booted again, and the camera step comes last in every script |
| Found | Text typed with no Chinese in it said nothing, and the news of a file stayed on while something else was typed (issue 28). Both are fixed, and the message was seen in the app |
| Found | The canvas said "No text yet" of a reader who had just typed something (issue 29). It now says which of the three empty states it is |
| Not reachable | The camera itself, the photo library and the open panel cannot be driven from a script, and a Simulator has no camera to refuse: the permission prompt is as far as a script can go |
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

## The wording of a count, and a suite that hung (26 December 2026)

| Step | Result |
| --- | --- |
| "Read 1 pages" | The status after a file is read, and after a picture is read, now says one thing in the singular and the rest in the plural (issue 25). Four tests, and four mutations caught |
| The print test on the Air | The Air has no printer, and AppKit then keeps paper in whole points: A4 read back 595 × 842 instead of 595.28 × 841.89. The test allowed a hundredth of a point; it now allows half a point and says why (issue 26). The app writes its PDF at the size asked for exactly |
| The suite that hung | `swift test` hung when the tests ran in parallel, on the Air and then on this Mac: several Vision readings at once left one waiting for an engine that never came back. A gate in the tests now lets one test read a picture at a time (issue 27) |
| Tests | `swift test` 181 green in 18 suites, three runs in a row, about three seconds each |

## Rounds 2 and 3 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| Mac, round 2 | 14 pictures: zoom in, fit and actual size on a page of a long text; paper and character-size changes; a small window; a file of one page and a file of 134 pages; a PDF with a text layer; a scanned PDF; a picture of Chinese. All three imports read back: "Read 1 page from good.pdf.", "Read 1 page from scan.pdf." (the OCR path) and "Read 16 characters from the picture." At most 121.2 % of one core and 276 MB |
| Phone, round 2 | 12 pictures: the same three imports, actual size, zoom out, fit, dark reading, a paged worksheet and its next page, Page Setup on a late page, and typing after a chosen text |
| Tablet, round 2 | 12 pictures of the same steps on the iPad Pro 13-inch |
| Found | On the phone at actual size the page is wider than the screen and cannot be moved: the first character of every line is out of sight. And the first step up from fit goes to 125 % of the printed page, which is more than twice the page that was on the screen (issue 31) |
| Mac, round 3 | 9 pictures: one long line, a poem of short lines, mixed text, the inspector on, after a change and off, the menu bar, and a small window at fit and at actual size. The menu bar was read back item by item: one File, one View, and a Go menu whose page items are disabled in scroll mode, as they are meant to be |
| Phone, round 3 | 10 pictures: the same three texts, the last and the first page in paged mode, and four with the largest accessibility text size: reading, Page Setup, a status line and the empty canvas. The field grows to two lines and "Practice worksheet" wraps; nothing is cut off |
| Issue 31 | Fixed by TDD: five tests, seven mutations caught, `swift test` 196 green in 18 suites. Seen in the apps in round 4 |

## Round 4 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The build | Both apps rebuilt on the Air at `5bdafb1` with the fix of issue 31: **BUILD SUCCEEDED** for macOS and for the Simulator |
| Phone | 8 pictures. The canvas reported the scale it fitted (0.605); one step up gave 0.756 and two gave 0.945; a step down from fit gave 0.484; actual size gave 1. At actual size, in scroll mode and in paged mode, the page starts at its leading edge with the first character of every line in sight, where before it was centred and cut off on both sides |
| Tablet | 8 pictures of the same steps: the fitted scale is 1.0 on the iPad, so a step up is 1.25 and a step down is 0.8 |
| Mac | 7 pictures: one step up from fit, a small window at fit and at actual size, 200 % and 25 %, and text typed into a small window. At 200 % the sheet starts at the left of the window and runs off the right, where before it was cut off on both sides. At most 116.8 % of one core and 215 MB |
| Not a bug | The window asked for at 800 × 600 stayed at 1060 × 664: the step that closes the inspector came after the step that resizes the window in this script, and the inspector's own width is the minimum. The step order is wrong in the script, not in the app |

## The two reviews with fresh eyes, and what they found fixed (26 December 2026)

| Step | Result |
| --- | --- |
| The reviews | Two reviewers were given the screenshots and the source and no brief: a first-time reader who does not read Chinese, and a designer asked to sign the app off or not. The reader found 14 things and said no; the designer found 12 and said fail. One of the designer's findings was a blocker: on the Mac the slider that sets the size of the characters was drawn as a stub of about 15 × 22 pt |
| Tests first | 31 new tests were written before the code: the heading of a continued sheet, the name of a text, the window title and the place in the text, the first and last page, every message, the contrast of the tones, the text size of the reader, the size a page is drawn at, the hints of the empty canvas, the canvas of the phone, and the width of the Mac slider. They failed for the right reason (the types and the behaviour were not there), and then went green: `swift test` **227 green in 18 suites** |
| Mutation checks | **20 of 20 caught**: the heading without its count, a text naming its pages, the title without its place, the place never told, the first and last page, the words that were left out, each message without its next step, the old green of the second tone, the largest text size, the raise of a small page, the limit of the canvas, a worksheet raised, the text size not followed, the Mac told about the phone, and the slider put back into the row |
| The Mac slider | `CharacterSizeRow` is drawn under the Worksheet section on the Mac, where it has the width of the inspector. A test draws the real settings view at 260, 300 and 380 pt and measures the track in the pixels |
| The size of the page on the screen | The page is drawn larger for the larger text sizes (up to twice as large), and a page to read is drawn larger until its pinyin is 11 pt, as far as the edges of the canvas allow: 10.8 pt on the iPhone 17 Pro Max, where it was 8.8. A narrow canvas leaves 16 pt around the sheet instead of 40 pt. The paper is untouched |
| The colours | The second tone is `#1F7A4C` (5.0:1 on the paper, where it was 4.23:1), and the light canvas of the phone is the warm grey `#E9E8E5`, as on the Mac |
| Where the reader is | `Page 4 of 151` in a bar under the page, with the two buttons that turn the pages, in both modes; First Page and Last Page in the Go menu of the Mac; and `第1章（2/3）` for a sheet continued from a chapter |
| What the app says | Every message says what to do and that the page is unchanged; words that are not Chinese are said to have been left out; the empty canvas names the controls of its own platform and says what the app does; the app starts with nothing on the page; and a text no longer prints its name as a heading |
| Labels and controls | `Open a file…` everywhere, Print disabled with nothing to print, a `Read` / `Worksheet` control on the phone, `Page setup` instead of `AA`, labelled photo and camera buttons, the name of the text on the phone, the input cluster of the tablet capped at 680 pt, a status banner that does not lie over the sheet, and plain words in the settings |
| Not changed, on purpose | The paper stays white in the dark appearance, `Paper` keeps its name, there is no `Go to Page…` dialog, and the status banner does not go away by itself. Why is in `DECISIONS.md` |

## Round 5 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| Mac | 13 pictures of the real window: first launch, typed text, words left out, the Dao De Jing, page 4, a second sheet, the last page in paged mode, the worksheet with the inspector, a change in the inspector, the error banner, a long file and the dark appearance |
| Phone | 11 pictures of the same steps, 5 more at the largest accessibility text size, and 11 on the tablet |
| Found | The window grew by itself: 1060 × 760, then 1060 × 1533 with the first message under the page, then 1060 × 2040 with the long one, on a screen 923 points tall (issue 44) |
| Found | The scroll was out of step with the page bar: after a text was chosen the canvas showed chapter 18 while the bar said page 1 of 151, and a page asked for was scrolled to only a little (issue 45) |
| Found | At the largest text size a worksheet was drawn wider than the screen (issue 46) |
| Found | The navigation bar of the phone and the tablet was transparent, and the name of the text was written over the page (issue 47) |
| Found | The iOS unit tests had never been built: two tests named text sizes that do not exist (issue 48) |
| Not a bug | The dark picture of the Mac was the same as the one before it, because the Air's appearance is already dark: `appearance dark` changes nothing there. The light appearance is captured from round 6 on |
| Tests first | 15 new tests: 8 in `WorksheetSessionTests`, 7 in `WorksheetRenderingTests`. `swift test` **242 green in 18 suites** |
| Mutation checks | **16 of 16 caught** |
| The window | `.windowResizability(.contentMinSize)` alone did not stop the growth: the scripted check failed with the line and failed the same way without it. The message under the page was measured at no width, one character to a line, and the window's least size is the least size of what it shows: it is capped at four lines |

## Round 6 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled `7d9d6ae`, built both apps, ran the window check and its mutation (both failed the same way), and ran the iOS unit tests for the first time: **236 tests in 17 suites, one failure** |
| Mac | 11 pictures, in the light appearance as well as the dark one |
| Phone | 11 pictures, 5 at the largest accessibility text size, and 11 on the tablet |
| Seen fixed | The scroll follows the page bar on the phone and the tablet: a text chosen shows page 1 from its top, page 4 shows from its top, and the bar says what is shown. The worksheet at the largest text size fits the screen. The navigation bar is the colour of the canvas |
| Found | A page wider than the canvas is centred and cut off at both edges: at the largest text size the first characters of every line were out of sight (issue 49) |
| Found | A page asked for can land pages away, and a message in the bar of the tablet took the reader from page 150 to page 76 (issue 50) |
| Found | On the iOS Simulator the recogniser reads a bird as a crow when the characters are 36 pixels high, and reads the line with a confidence of 0.5; at 72 pixels it reads every character (issue 51) |
| The window, checked | On the Air at `38306e2`: every picture 1060 × 760 — **WINDOW CHECK PASS**; with the four-line cap taken out, the window grew to 1533 again — **the mutation is caught** |
| Tests first | 3 tests for the anchor of a page wider than the canvas, and 2 for what the recogniser tells Vision. `swift test` **247 green in 18 suites**; both apps build |
| Mutation checks | **7 of 7** for the anchor and **6 of 6** for the recogniser |
## Round 7 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled the fixes of round 6, built both apps, ran the window check, and ran the iOS unit tests: **250 tests in 17 suites** |
| Pictures | The window of the Mac, the phone, the phone at the largest text size and the tablet, each with the steps of the round before |
| Found | Choosing a text landed the reader deep inside it: page 72 of 151 on the phone while the bar said page 1 (issue 52) |
| Found | A message that took another line took the tablet from page 150 to page 148: the canvas was followed while it was being laid out again (issue 53) |
| Found | Switching between Read and Worksheet moved the reader three pages (issue 54) |
| Found | Zooming in on the Mac left the page shown from its middle, and a page zoomed in paged mode on the Mac could not be moved (issue 55) |
| Tests first | 9 new tests. `swift test` **256 green in 18 suites** |
| Mutation checks | **12 of 12 caught** |

## Round 8 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled the fixes of round 7, built both apps, and ran the iOS unit tests: **250 tests in 17 suites passed** |
| Mac | The pictures of the window, the load, the zoom, the zoomed page in paged mode and the grid; the window check: every capture 1060 × 760 — **WINDOW CHECK PASS** |
| Phone and tablet | The same steps on both, and the phone at the largest text size; the load check on both — **LOAD CHECK PASS** |
| Seen fixed | A text chosen, a message, Read/Worksheet and a zoom all keep the reader's place: the pictures of the phone, the tablet, the zoom and the grid show the page from its top and its leading edge |
| Found | The page bar went back a page about three and a half seconds after the reader turned to the last page on the tablet, and whenever a banner changed the height of the canvas: `Page 151 of 151` became `Page 150 of 151` (issue 56) |
| Found | On the Mac a text that was just chosen was shown 207.5 pt below the top of its first page (issue 57). Two instrumented runs on the Air showed the canvas landing 207.5 pt from where it was asked for, and the asks that followed doing nothing |
| Not a bug | The `GRID CHECK` failed on the Mac and on the phone because the check counted `index=72` and both scripts turn to `page 73`: the app held the place in every state |
| App-level mutations | `follow`, `grid` and `hold` **caught** by the state of the app; `zoom` **caught** by its picture; `retry` and `debounce` **missed** — the harness cannot scroll by hand, so the scenarios cannot tell |
| Tests first | 17 new tests. `swift test` **273 green in 18 suites**; both apps build |
| Mutation checks | **16 of 16 caught** |

## Round 9 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled `999631b`, built both apps and ran the iOS unit tests. **WINDOW CHECK PASS**, **GRID CHECK PASS** (Mac and phone), **LOAD CHECK PASS** (phone and tablet), and **JUMP CHECK FAIL** on the tablet |
| Found | On the tablet a text that was just chosen was shown from page 8 of 151, and the page bar stayed on page 150 of 151 after the reader turned to the last page (issues 58 and 59) |
| Looked into | Two instrumented runs on the Air, with the canvas saying what it was doing: the new canvas was right to begin with, and the asks that followed could not bring it back |
| Not a bug | Every Mac picture of the round is of a window that is not in use: the screen of the Air had been locked since 19:48, and a locked screen keeps an app from becoming the active one |
| App-level mutations | `newcanvas` **caught** by its picture; `endoftext` was reported caught and was not — the mutated build and the real one produced the same states and byte-identical pictures |
| Tests first | 5 new tests, three of them failing first. `swift test` **277 green in 18 suites** at the last whole run, which was before the fifth test was added; the rendering suite, 76 tests, was run again after it |
| Mutation checks | **12 of 12 caught** |
| Committed | `8bb4d59` |

## Round 10 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled `8bb4d59`, built both apps and ran the iOS unit tests: **272 tests in 17 suites passed** |
| Mac | 11 pictures, the load check (the picture after a text is chosen is the same file as the picture after turning back to page 1) and **GRID CHECK PASS** |
| Phone | 11 pictures, the load check (page 1 six seconds after a text is chosen) and **GRID CHECK PASS** |
| Tablet | **LOAD CHECK FAIL**: a text that was chosen was still shown from page 8 of 151. **JUMP CHECK FAIL**: at the end of a text shown as a page to read, a message took the reader from page 151 to page 147 |
| App-level mutations | Both were reported caught and neither was: the real build failed both checks |
| What it showed | The fixes of round 9 had not touched the cause: the canvas was moved while nothing in the app had asked it to scroll |
| Pictures | 7 runs copied into `docs/screenshots/round-10/` (19 MB) |

## Round 11 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled `77ebf8c`, built both apps and ran the iOS unit tests: **280 tests in 17 suites passed** |
| Mac | The pictures of the window, the load and the grid; the load check (the picture after a text is chosen is the same file as the picture after turning back to page 1) and **GRID CHECK PASS** |
| Phone | The same three runs; **LOAD CHECK PASS** (new: a text that is chosen shows page 1), **GRID CHECK PASS** |
| Tablet | **LOAD CHECK FAIL**: a text that was chosen was still shown from page 8 of 151. **JUMP CHECK FAIL**: at the end of a text shown as a page to read, a message still took the reader from page 151 to page 147. **BACK CHECK PASS** (new): turning to page 150 and back to page 0 leaves the reader on page 1 |
| App-level mutations | `nogone` **missed** — the frames of a sheet are reported as it leaves, so its last frame is already off the canvas; `noask` was reported caught and was not, because the real build failed the same check |
| What it showed | The ledger took away a real defect — the frames of sheets that had gone — and it fixed the phone; it did not fix the tablet |
| Tests first | 8 tests for the ledger, three of them failing first. `swift test` **285 green in 18 suites** |
| Mutation checks | **11 of 11 caught** |
| Committed | `77ebf8c`, pushed to `orangepi` and mirrored to GitHub |

## Round 12 on the Air (26 December 2026)

| Step | Result |
| --- | --- |
| The job | It pulled `4a3be64`, built both apps and ran the iOS unit tests: **290 tests in 17 suites passed** |
| Mac | 11 pictures, the load check (the picture after a text is chosen is the same file as the picture after turning back to page 1) and **GRID CHECK PASS**. As in rounds 9 to 11 the screen of the Air was locked, so the window in the pictures is one that is not in use |
| Phone | 11 pictures, **LOAD CHECK PASS**, **GRID CHECK PASS** |
| Tablet | **LOAD CHECK PASS** (a text that is chosen shows page 1), **JUMP CHECK PASS** (a message at the end of a text leaves the reader on page 151), **BACK CHECK PASS**. All three are new: rounds 9, 10 and 11 failed the first two |
| App-level mutations | `lazy` (the lazy stack put back) **caught** by the jump check: three states off the last page, while its load check passed. `noheight` (the fixed height of a drawn sheet taken out) **missed**: both checks passed and every picture is byte-identical to the real build's |
| What it showed | The two tablet defects of rounds 9 to 11 are gone. A canvas that estimates where its sheets are is what the jump check needs: with the lazy stack back, a message takes the reader off the last page. The frame of a sheet changes nothing while the model of the heights is right, and a model that is wrong is caught by the tests of the library |
| Tests first | 10 tests (7 for the heights of the sheets, 3 for the sheets that are drawn), failing first. `swift test` **296 green in 18 suites** |
| Mutation checks | **19 of 20 caught** in the library; the one missed is the frame in the canvas itself, which the app cannot tell from the real build either |
| Committed | `ca9486f` (the heights), `4a3be64` (the canvas laid out in full) |
| Pictures | 13 runs copied into `docs/screenshots/round-12/`, the two mutation runs among them |

## On the iPhone (26 December 2026)

| Step | Result |
| --- | --- |
| The ask | "only tested in the simulator? deploy to my iPhone" — the first run of the app on real hardware |
| The phone | `vdsiPhone`, an iPhone 18 Pro Max on iOS 27.4, paired with this Mac and reached over the local network |
| The build | `xcodebuild -scheme Hanzi-iOS -configuration Debug -destination id=00008160-001578D93A800036`: **BUILD SUCCEEDED**, signed with the Apple Development identity in the keychain and the team provisioning profile. No team ID is committed |
| Installed | `devicectl device install app`: `local.hanzi.HanziMobile` is on the phone |
| Launched | The app came up in dark mode with its empty state; the picture was taken from the phone with `devicectl device capture screenshot` |
| Scripted run | The debug harness was given a script in the app's own container: choose the Dao De Jing, turn to the last page, turn back. The states read back from the phone: `pages=129 index=0`, then `index=128` (the last page), then `index=0` |
| What it shows | The canvas of a real device lays out and turns pages as on the Simulator: 129 pages in worksheet mode at a fitted scale of 0.685, the last page reached and the first page reached again |
| Not covered | Reading mode (the phone was in worksheet mode, the setting it was left in), the camera, the photo picker, Share and print, VoiceOver, and everything that needs a finger. The twelve rounds before this were run on Simulators and on the Mac |
| Pictures | Two pictures from the phone were looked at and are not in the repository: they show a personal device |

## Round 13 on the Air (27 December 2026)

| Step | Result |
| --- | --- |
| The ask | "make the pages the size of the configured paper page … make it look more like a paper pages/notebook": every page is the whole sheet, with the text at the top of it and paper under it |
| What changed | `WorksheetPageView` gives every sheet the height of the paper, `WorksheetSheetStack` gives every page the same height, a page that is turned to is fitted whole, and the sheet of a turned page is `WorksheetPanning.sheet(of:)`. The paginator is untouched, so a text keeps the pages it had |
| Tests first | 5 new or changed tests failed first, for the right reasons. `swift test` **301 green in 18 suites** once the sheet of a turned page was a function of its own |
| Found by a test | A sheet fitted to its room can come back a rounding hair larger than the room, which put a fitted page into a scroll view and took the swipe that turns it away (issue 65) |
| Mutation checks | The paper pages: **12 of the 12 applied mutations caught**; a thirteenth could not be applied because its text occurs twice in the file. The one missed in the first run — the size of the sheet of a turned page, which no test reached — is caught now that the size is a function of its own |
| The job | It pulled `37bb3fb`, built both apps and ran the iOS unit tests: **295 tests in 17 suites passed** |
| Phone | 11 pictures, **LOAD CHECK PASS**, **GRID CHECK PASS**, **PAGED CHECK PASS** (new: one page at a time shows page 1, page 73 and page 151), **JUMP CHECK PASS** |
| Tablet | **LOAD CHECK PASS**, **JUMP CHECK PASS**, **BACK CHECK PASS**, **PAGED CHECK PASS** |
| Mac | **LOAD CHECK FAIL**: a text chosen after two texts had been typed landed on page 2 of 151. **GRID CHECK PASS**, **PAGED CHECK PASS** |
| Looked into | Five variants of the script on the Air: one text typed, or none, lands on page 1; two texts typed lands on page 2, every time. An instrumented run then showed the ledger losing the frame of page 1: the canvas was laid out again when the bar that turns the pages came, SwiftUI made a new sheet for the page, and the sheet before it went after the new one had been laid out and took its frame with it (issue 66). The instrumentation is not committed |
| The fix | `gone(_:of:stillDrawn:)`: a sheet whose page is still drawn keeps its frame. One test, **3 of 3 mutations caught**; `swift test` **302 green in 18 suites** |
| Round 13 again | It pulled `3dbf6c6` and ran everything again: **LOAD CHECK PASS** on the Mac (the picture after a text is chosen is the same file as the picture after turning back to page 1), **GRID CHECK PASS**, **PAGED CHECK PASS**; every check of the phone and the tablet passes; iOS unit tests **296 in 17 suites** |
| App-level mutations | `stilldrawn` (Mac) **caught**: the load check fails and the picture differs. `gridonly` (tablet) **caught** by its picture. `raise-when-paged` (phone) **caught** by its picture |
| Committed | `37bb3fb` (every page a whole sheet) and `3dbf6c6` (the ledger) |
| The message of `37bb3fb` | It is the message of `f8ff42e`, an older commit: a stale file was used when the commit was made. The files of the commit are right, its message is not. It is left as it is (27 December 2026): rewriting it would change the eight commits after it and force-push both remotes |
| Pictures | 16 runs copied into `docs/screenshots/round-13/`, the three mutation runs among them |

## Round 14 on the Air (27 December 2026)

| Step | Result |
| --- | --- |
| The ask | "review apple HIG and related standards and up-to-date SwiftUI best practices and revise the design accordingly" |
| What was read | 173 pages of Apple's Human Interface Guidelines, and four reviews of the app against them: the Mac chrome, the phone and the tablet, type and colour and accessibility, and SwiftUI practice. `DESIGN.md` was revised before any code |
| What changed | The reading column never sets the pinyin under 11 pt and cuts its rows by the width of a syllable; the worksheet is raised like a page to read and follows the reader's text size; the bar that turns the pages is 44 pt and grows with the text size; Increase Contrast deepens the muted pinyin and the grid; the page setup disables what changes nothing, says what it does in a section footer, draws the character size as a labelled slider and has a `Cancel` that puts the settings back; a typed text is named by its first words; the Mac has one home for paper (`Page Setup` in the toolbar), `Texts` in the File menu, title case in the View menu and a progress indicator while a text is read; the phone and the tablet have the system navigation bar, the page setup at half height on a phone, a clear button, the reading indicator in the status line and 44 pt targets |
| Tests first | 15 tests written first and failing for the right reasons; `swift test` **316 green in 18 suites**; **19 of 19 mutations caught** |
| The keys that turn the pages | They had never worked. The items of the menu bar are built once, when the app starts with nothing on the page, and an item gated with `.disabled` stays disabled for as long as the app runs; AppKit matches the key equivalent of an item that is disabled and does nothing with it. Gating the items from the state of the window (`focusedSceneValue`) was tried and did not help: the commands are laid out again when the text changes, the items are not (issue 67). No item of the menu bar is gated now; 5 tests, **18 of 18 mutations caught**, `swift test` **322 green in 18 suites** |
| Committed | `30f8d90` (the design), `12f8f1b` (the two tests that fail on the phone and the tablet), `fd3fd8d` (the keys, gated; superseded), `226ef73` (no gates) |
| The job | It pulled `226ef73`, ran the library suite (**322 tests in 18 suites passed**), built both apps and ran the iOS unit tests: **317 tests in 17 suites passed** |
| Mac | **EMPTY RUN CHECK PASS** (every item is offered, and a command does nothing when there is nothing to do), **KEYS AND OFFER CHECK PASS** (the keys turn the page in both ways of showing it, and all nine items are offered with a target and an action), **NAME CHECK PASS** |
| Phone | **LOAD**, **PAGED**, **GRID**, **JUMP** and **BACK CHECK PASS** |
| Tablet | **LOAD**, **PAGED**, **GRID**, **JUMP** and **BACK CHECK PASS** |
| Controls | The same three phone pictures taken twice are byte-identical once the status bar is cropped away |
| App-level mutations | **8 of 8 caught**: `name`, `keys`, `deadturn`, `printgate-keys` and `printgate-empty` on the Mac, `clear`, `detents` and `hit` on the phone |
| The round was stopped once | A check written for this round could not pass: its pattern had to match a whole line, and the state line of the Mac goes on after the status. The round was stopped, the check was corrected and the round was run again; nothing from the first run is used as evidence |
| The pictures of the Mac | The display of the Air had gone to sleep, and the window server gave back blank white frames for the three Mac runs; a check that only counts how a picture was taken passed on them. The Mac runs were repeated with the display kept awake: every check passes and all 15 pictures are real. A check that the two pictures of a page turn must differ was tried and dropped: two pictures of the same page differ as well, so it could not fail |
| Pictures | 19 runs copied into `docs/screenshots/round-14/`, three of them mutation runs |
| Not covered | The items of `NEEDS_HUMAN.md` are unchanged: the camera prompt, the photo library, the open panel, printing, finger input, VoiceOver, Reduce Motion, pinch to zoom and the shipping decision. The app is never the one in front on the Air, so every Mac picture shows a window that is not in use |
