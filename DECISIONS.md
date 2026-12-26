# DECISIONS.md

The choices made on the unattended run that began on 26 December 2026, with why. Decisions already
settled in `AGENTS.md` are not repeated here unless one of them was revised; a revision says so.

## Where the apps are exercised

The brief asks for the real apps to be launched and every shortcut to be pressed. Two things make
that impossible to do by hand on this machine:

- `osascript` and System Events are refused (`-1728`, `-600`), so no script can click a button or
  send a keystroke, and no script can resize a window.
- The MacBook Air that was named as the foreground test machine cannot be driven over SSH:
  `screencapture` fails with "could not create image from display" and System Events reports
  `-1719`. Its test suites also hang.

The user is away for the whole run, so the apps are launched on this Mac and captured with
`screencapture`, which does work. Shortcuts are sent from inside the app, through the real menu
bar (`NSApplication.performKeyEquivalent`), by a debug-only harness. That exercises the menu item
and its key equivalent, which is the part a person would exercise; what it does not exercise is a
human finger on the key, and that is listed in `NEEDS_HUMAN.md`.

## The simulators

The brief prefers `iPhone 17 Pro Max, iOS 26.0`. This machine has only the iOS 27.3 runtime and no
iPhone 17 Pro Max, so the phone is checked on **iPhone 18 Pro Max** and the tablet on
**iPad Pro 13-inch (M5)**, both on iOS 27.3.

## Printing and sharing write the whole document

Print (⌘P) and the phone's Share wrote only the page being shown. A reader who opens a text of
five chapters and prints gets one page, which is not what printing means in any other app. Both
now write every page of the document. The page being shown is still the page being read.

## A page is a sheet of paper, in both modes

`AGENTS.md` settles that a worksheet page is the whole sheet because the sheet is what is printed.
The code did not hold to it for a long text: one chapter became one page however long it was, so
the sheet on the screen grew taller than the paper while the PDF split the same rows over several
pages. A page is now at most one sheet in the practice worksheet, and the rows are cut to what
fits, counting the room the heading takes on the first sheet. This keeps the settled decision and
makes the screen and the paper agree.

## The pinyin is the rounded face of the system

`AGENTS.md` settles the pinyin on a rounded system face, and the brief describes the design the
same way; the code used Bradley Hand on the Mac and the rounded face on the phone. The code now
follows the decision on both platforms, and the PDF draws the same face as the screen. The face
is asked for by the name the system gives it (`SFProRounded-Medium`); where a system does not
answer to that name, the rounded design of the system font stands in.

## The room after a clause

A Chinese comma already leaves half of its square empty. The reading column added a third of a
character on top of that, which made the lines look loose. The room after a clause is now 0.18 of
a character: still more than the room between two characters of a word, which is what the test
checks, and no longer a hole in the line.

## A file that cannot be read leaves the page alone

A file with no Chinese in it used to be accepted: the status said pages had been read and the
page came out empty, so the reader lost the text they already had. A file is now refused with a
message that says what was wrong, and the text on the page is left as it was. The same holds for
a picture in which nothing Chinese is found.

## The camera is asked for, not taken

The phone app opened the camera without checking, so a reader who had refused the camera got a
black screen. The app now asks, and a refusal is answered with an alert that opens Settings
rather than a dead end. On a device with no camera the status line says so.

## A line does not end with one character standing alone

The reading column wraps a line to the width of the page, and a line could end with a single
character on a row of its own. The last two rows of a line are now balanced when the last holds
fewer than three characters.
