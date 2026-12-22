# Hanzi

A Chinese handwriting-practice worksheet, on macOS, iOS, and iPadOS.

Give it Chinese characters — typed, pasted, or photographed — and it lays them out the
way a handwriting workbook does: the pinyin written above each character, the character
in a 田字格 (the dashed-cross square Chinese practice grids use), eight to a row, and the
rows grouped by 介音 so that every character in a row opens its final the same way.

## What it does

- **Pinyin for every character**, including polyphonic characters. 行 reads xíng on its
  own, háng in 银行, and the reading comes from the phrase around it, not from a guess.
- **Grouped by 介音.** The i group holds finals that open with i, the u group those that
  open with u, and the ü group those that open with ü. This is how the characters are
  taught, and it is how the reference worksheets are laid out.
- **On-device OCR.** A photo of a Chinese page is read with Apple's Vision framework in
  Simplified or Traditional Chinese. Nothing leaves the machine.
- **A printable worksheet.** The same page on screen and as a PDF.

## Usage

**macOS** — drop an image on the window, import a file, paste text, or type Chinese
directly. Export the worksheet as a PDF to print.

**iOS and iPadOS** — photograph a page with the camera, or pick one from the photo
library. The worksheet appears on screen and can be shared or printed.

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

## License

MIT. Copyright © 2026 Vernon Stinebaker.
