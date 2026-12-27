# Hanzi

A Chinese handwriting-practice worksheet, on macOS, iOS, and iPadOS.

Give it Chinese characters — typed, pasted, photographed, or read from a text — and it shows them
the way a reader wants to see them: the characters on a warm page, the pinyin under each of them, in
the order the text was written in, with the punctuation written with the character it follows.

Turn on the practice worksheet and the same text is laid out to be written in: the characters in a
田字格 (the dashed-cross square Chinese practice grids use), the grid fitted to the paper it is
printed on.

## What it does

- **Pinyin for every character**, including polyphonic characters. 行 reads xíng on its
  own, háng in 银行, and the reading comes from the phrase around it, not from a guess.
- **Read first, write second.** The page is the text itself; the practice worksheet is a mode
  the reader turns on, and the printed sheet is the worksheet.
- **The order of the text is kept.** Nothing is moved to another row to group it: the
  characters are written out in the order they were read, with their punctuation and their lines.
- **Nothing empty on the sheet.** A row is only as long as the text in it, and there are no blank
  squares to fill in.
- **A page setup.** A4, Letter, A5, or Legal; the grid is fitted to the paper, the lines of the
  grid can be hidden, and the size of the characters can be changed — the rows follow it.
- **A page is a sheet of paper.** Every page is the whole sheet it will be printed on: the text sits
  at the top and the room under it is paper, so a page reads like a page of a notebook. A worksheet
  page is the same sheet with squares on it. Either way it floats on a canvas with room around it,
  a page that is turned to is fitted to the window, and View ▸ Zoom In, Zoom Out, Actual Size and
  Zoom to Fit set the size by hand. The window is named after the text and the page — 道德经 · 第1章.
- **On-device OCR.** A photo of a Chinese page is read with Apple's Vision framework in
  Simplified or Traditional Chinese. Nothing leaves the machine.
- **A text library.** The Dao De Jing comes with the app, one chapter to a page, and a text of
  your own can be opened from a file: a PDF, a Word document, or plain text.
- **A printable worksheet.** The same page on screen and on paper: File ▸ Print… on the Mac,
  where the PDF menu of the print panel saves it as a PDF.

## Usage

**macOS** — drop an image on the window, open a file, paste text, or type Chinese directly. The
actions are in the toolbar; Page Setup… is the system page layout panel and chooses the paper,
Print… prints the worksheet through the system print panel, and ⌘, opens the settings of the app.

**iOS and iPadOS** — photograph a page with the camera, or pick one from the photo
library. The worksheet fills the screen and can be shared or printed.

## What still needs a person

Hanzi was finished and exercised by an unattended run: the real apps were launched on macOS, on
an iPhone Simulator and on an iPad Simulator, and driven through their states with screenshots
in `docs/screenshots/`. A few things need a device or a person — the camera on a real phone,
the photo library, the open panel, printing on a real printer, a finger on the keys and on the
screen, VoiceOver and Reduce Motion — and two need a decision: pinch to zoom on the phone, and
signing a build for shipping. They are listed in [NEEDS_HUMAN.md](NEEDS_HUMAN.md).

## Building

```bash
git clone https://github.com/vernonstinebaker/hanzi.git
cd hanzi

swift test                                  # the engine's tests
swift run Scripts/GeneratePinyinData.swift # regenerate the embedded pinyin table

xcodebuild -project Hanzi.xcodeproj -scheme Hanzi \
  -destination 'platform=macOS' test
xcodebuild -project Hanzi.xcodeproj -scheme Hanzi-iOS \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

The Xcode project is the JSON `project.xcproj` format and is maintained by hand.
Signing comes from `Config/Local.xcconfig`, which is gitignored; copy
`Config/Local.xcconfig.example` to get started.

## Data

`Vendor/pinyin-data.txt` and `Vendor/phrase-pinyin-data.txt` come from
[mozillazg/pinyin-data](https://github.com/mozillazg/pinyin-data) and
[mozillazg/phrase-pinyin-data](https://github.com/mozillazg/phrase-pinyin-data).
Both are MIT licensed. `Scripts/GeneratePinyinData.swift` turns them into a compressed
table embedded in the library.

`Vendor/dao-de-jing.txt` is the text of the 道德經 (王弼本) from
[Chinese Wikisource](https://zh.wikisource.org/wiki/道德經_(王弼本)), which is CC BY-SA 4.0;
Laozi's text itself is in the public domain. `Scripts/FetchDaoDeJing.swift` fetches it and
`Scripts/GenerateDaoDeJingData.swift` turns it into the chapters embedded in the library.

## License

MIT. Copyright © 2026 Vernon Stinebaker.
