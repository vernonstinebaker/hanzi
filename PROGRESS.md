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

