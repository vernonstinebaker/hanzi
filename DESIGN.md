# DESIGN.md

What Hanzi looks like and why. This is the design the code follows; where a number here
disagrees with the code, the code is the bug.

## What the app is

Hanzi turns Chinese text into something a learner can read and write: a page to read, with
the pinyin under every character, and a practice worksheet of 田字格 squares to write in.
It is a quiet tool for a person sitting with a book, so the design is a sheet of paper on a
desk and nothing else.

## The sheet

Everything happens on one sheet of paper.

- The sheet is the paper the reader has chosen (A4, Letter, A5, Legal), drawn to scale, with
  5 pt rounded corners and a soft shadow that belongs to the sheet and not to the text on it.
- The sheet floats on a canvas with room around it: 40 pt in a window 600 pt wide or wider,
  and 16 pt in a narrower one, so that a phone is not a fifth canvas. In the light appearance
  the canvas is `#E9E8E5` on both platforms, a shade darker than the paper, so the sheet
  stands out from it.
- A text of more than one page carries a bar under the page: `‹ Page 4 of 151 ›`. The bar has
  a room of its own, so it never lies over the sheet, and it is there in both ways of showing
  the pages: a swipe is not the only way to turn one, and a page zoomed bigger than the
  screen is moved around in a scroll that would otherwise take every drag. The bar is at
  least 44 pt tall, so that its buttons are easy to hit, and it grows with the reader's text
  size.
- A page is at most one sheet in both modes. A long text is cut into as many sheets as it
  needs, and the PDF writes a page for every sheet: the screen and the printer agree.
- Every page is the whole sheet of paper, read or written. The text sits at the top of the
  sheet and the room under it is paper: a page looks like a page of a notebook, and a short
  text is not a strip of characters. A practice worksheet is the same sheet with squares on it.

## Colour

| Token | Value | Used for |
| --- | --- | --- |
| Paper | `#FAF8F5` | The sheet. The warm off-white of a book, not office paper. |
| Grid | `#CCE0CC` | The lines of the 田字格 squares and the dashed cross inside them. |
| Character | `#1A1A1F` | The character in a square, and in the reading column. |
| Pinyin | `#333338` | The pinyin under a square of the worksheet. |
| Reading pinyin | Black at 55% | The pinyin of the reading column: it sits back from its character. |
| Canvas (light) | `#E9E8E5` | The desk the sheet lies on. |
| Canvas (dark) | The system's under-page background | The desk in the dark appearance. |

The paper stays paper in both appearances. The sheet is a lit object on a desk, so the
character keeps its contrast in the dark appearance too; only the desk around it darkens.
Nothing in the app draws a second, dark version of the sheet.

The four tones have four hues that stay apart from each other and from the green of the
grid, for the reader who asks for tone colours:

| Tone | Colour |
| --- | --- |
| First | `#BF382B` |
| Second | `#1F7A4C` |
| Third | `#296BB0` |
| Fourth | `#7A4599` |

A syllable with no tone of its own keeps the colour it is written in when the colours are
off. The same colours are used in the reading column, in the worksheet and in the PDF.

Every one of the four colours, and the muted pinyin of the reading column, reaches at least
4.5:1 against the paper: the pinyin is the smallest text on the sheet, and a colour that
cannot be read is not a colour.

When the reader has asked the system for more contrast, the muted pinyin of the reading
column is black at 78% and the grid a deeper green: the quiet colours step forward without
the sheet changing its look.

## Type

- **Characters** are written in **Kaiti SC**, the brush face of a Chinese writing book. The
  system face stands in where Kaiti is not installed.
- **Pinyin** is written in the **rounded system face** (`SFProRounded-Medium`, falling back
  to the rounded design of the system font). It is calm under the brush face and stays
  legible when it is small.
- A character is drawn at 60% of its square; the pinyin under a square at 26% of the square
  (never smaller than 9 pt on the paper, which is as much as the narrowest square can hold); the pinyin of
  the reading column at 38% of the character, and never smaller than 11 pt.
- A syllable is written at its size. A unit of the reading column is as wide as its character
  or as wide as its syllable, whichever is wider, so a long syllable is not shrunk to fit
  under its character.
- The heading of a page is 17 pt semibold, in the character colour at 80%, and starts where
  the first square starts.
- The paper does not change with the reader's text size; the screen does. A page is drawn
  larger for the accessibility text sizes, up to twice as large, and is moved around in the
  window when it no longer fits. What comes out of the printer is the paper.
- A page is never drawn so small that its pinyin cannot be read: it is drawn larger until the
  pinyin is 11 pt, as far as the edges of the canvas allow. A page that is turned to is
  fitted whole instead, so that a swipe still turns it. A worksheet is raised in the same way
  as a page to read.

## The two faces

**Reading.** The characters stand on their own with the pinyin under each, flowing like the
lines of a book. There are no squares. The eye pairs a syllable with its character because
the gap between them (6% of the character) is far smaller than the gap to the next line
(70%). Characters of a line are set close (14%), and a clause is set off by a little extra
room (18%) on top of the space a Chinese comma already leaves. A line never ends with one
character standing alone: the last two rows are balanced.

**Practice worksheet.** The same text in 田字格 squares, eight to a row or as many as the
paper takes, with the pinyin under each square. The lines are quiet: they are there to be
written in. A punctuation mark is written after the square of the character it follows; it
has no square of its own and takes none of the room the pinyin needs. No square is left
empty and there are no blank rows at the end. The room for the pinyin is kept even when the
pinyin is not written, so the rows of a sheet never move.

## Page setup

The page setup is one form, in the inspector of the Mac and in a sheet on the phone and the
tablet. It says what it does: `Scroll` or `Paged` for the way the pages are shown, `Read` or
`Worksheet` for what a page shows. A control that changes nothing is disabled rather than
left looking as though it does. The sheet can be dismissed with `Cancel`, which puts the
settings back the way they were, or `Done`, which keeps them. Paper is chosen in the page
setup and nowhere else.

## Motion

The app moves once: a page turn in the page-by-page mode on the Mac is a short cross-fade,
which the next turn interrupts. Nothing else animates; scrolling is the system's. When the
reader has asked the system for less motion, the page is simply there.

## Accessibility

- A character and the pinyin under it are one element to a screen reader, and are said as
  one thing: the character, the punctuation written with it, the pinyin, and the name of the
  tone ("天, tiān, first tone"). An empty square is said as an empty square.
- The tones are named as they are taught: first, second, third, fourth, neutral.
- Nothing is said twice: the pinyin drawn in the row and the punctuation drawn beside a
  square are hidden from a screen reader, because the square already says them.
- Every control has a label, including the icon-only buttons of the phone, and every button
  on a phone or a tablet can be hit in a square of 44 pt.
- The heading of a page is a heading to a screen reader, so that a long text can be gone
  through chapter by chapter. Turning a page from the bar, and every message the app shows,
  are announced.
- The text of a page can be copied from the page's menu, as the text of any document can.
- On the Mac everything can be done from the keyboard: ⌥⌘← and ⌥⌘→ turn pages, the arrow keys
  turn them in the page-by-page mode, ⌘= ⌘− ⌘0 ⌘9 zoom, ⌘, opens Settings, ⌘P prints,
  ⌘O opens a file, ⌥⌘I shows the inspector. ⌘← and ⌘→ are left to the system, which changes
  the keyboard layout with them: they belong to a reader who writes Chinese.

## The icon

The icon is one 田字格 square with the character 天 written in it, on the app's own paper.
It is the object the app is named for, and it is still legible at 16 pt. The three
directions that were explored are in `docs/icon-directions/`: the single square (chosen), a
sheet of nine squares, and the character with its pinyin.

- On iOS the icon fills its square edge to edge, as the system requires.
- On macOS the icon is the same artwork as a rounded sheet with transparent corners,
  occupying 83% of its canvas, which is what a Mac icon occupies.

## What is deliberately not there

- No badges, no counters, no streaks, no accounts, no network. The app never asks for
  anything but the camera, and only when a photo is taken.
- No dark version of the sheet.
- No animation of the text itself: the text does not fade in, and it does not reflow while
  it is being read.
