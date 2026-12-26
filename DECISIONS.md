# DECISIONS.md

The choices made on the unattended run that began on 26 December 2026, with why. Decisions already
settled in `AGENTS.md` are not repeated here unless one of them was revised; a revision says so.

## Where the apps are exercised

The brief asks for the real apps to be launched and every shortcut to be pressed. Two things make
that impossible to do by hand on this machine:

- `osascript` and System Events are refused (`-1728`, `-600`), so no script can click a button or
  send a keystroke, and no script can resize a window.
- The MacBook Air that was named as the foreground test machine could not be driven from an
  SSH login alone: `screencapture` fails with "could not create image from display" and System
  Events reports `-1719`. It can be driven from its own Aqua session, which is how the rounds
  are run there now; see "How the MacBook Air is driven".

The user is away for the whole run, so the apps are launched on this Mac and captured with
`screencapture`, which does work. Shortcuts are sent from inside the app, through the real menu
bar (`NSApplication.performKeyEquivalent`), by a debug-only harness. That exercises the menu item
and its key equivalent, which is the part a person would exercise; what it does not exercise is a
human finger on the key, and that is listed in `NEEDS_HUMAN.md`.

## The rounds run on the MacBook Air

The rounds of tests in the real apps were started on this Mac and then moved to
`vdsmacbookair`, at the user's request: nothing of the run takes over the screen of the
machine the user is working on. The Air has a console session, Xcode 27.0 and the iPhone 17
Pro Max the brief prefers, so it is also the better machine for the rounds. The work is
pushed to `orangepi` so that the Air can check it out; the mirror to GitHub follows from
there, and is verified at the end of the run as the brief asks.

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

## The settings that were dead in the worksheet

Tone colours and Show pinyin did nothing in the practice worksheet, and the PDF wrote the
pinyin whatever the reader had chosen. Both now govern the worksheet and the paper as well
as the reading column, and the room for the pinyin is kept when it is not written, so that
turning it off moves no row and cuts no sheet differently. The colours of the tones live in
the theme, so the three places that draw pinyin cannot drift apart.

## What a screen reader says

A character and the pinyin under it are two pieces of text, and a screen reader read them
as two unrelated strings. They are now one element with one label: the character, the
punctuation written with it, the pinyin, and the name of the tone. The pinyin and the
punctuation drawn beside a square are hidden from a screen reader, because the square
already says them.

## The motion of a page turn

The app had no motion of its own. A page turn on the Mac is now a short cross-fade that
the next turn interrupts, and it is taken away when the reader has asked the system for
less motion. Nothing else moves.

## Zoom on the phone, and why there is no pinch

The phone and the tablet have a Zoom section in Page Setup. A pinch gesture was left out
on purpose: the page-by-page mode already uses a swipe to turn the page, and a pinch on
the same view would fight it. A person has to decide which gesture wins; that is in
`NEEDS_HUMAN.md`.

## The icon

Three directions were rendered and looked at: one 田字格 square with 天 in it, a sheet of
nine squares, and the character with its pinyin. The single square was chosen: it is the
object the app is named for, it matches the design, and it is still legible at 16 pt,
where the sheet of nine turns to noise and the pinyin turns to a smudge.

iOS carries the full-bleed master, as the system requires. macOS does not mask an icon, so
it carries the same artwork as a rounded sheet with transparent corners; a real Mac icon
(Calculator) occupies 83.6% of its canvas, and this one occupies 83.0%. The ten sizes the
Mac catalog asks for were made from that master by resampling, which is a size change and
not a change to the artwork.

## A line does not end with one character standing alone

The reading column wraps a line to the width of the page, and a line could end with a single
character on a row of its own. The last two rows of a line are now balanced when the last holds
fewer than three characters.

## How the MacBook Air is driven

An SSH login to the Air lands in launchd's `Background` domain. Nothing can draw there, and a
test process blocks in the font registry. Every job that needs a window is therefore run inside
the console user's Aqua session, by bootstrapping a throwaway LaunchAgent into `gui/501` and
removing it when the job has finished. The Air's screen is not locked and its display is awake,
so the app runs there as it would for a reader, and nothing of the run touches this Mac.

The app is started by running its binary, not with `open -a`. An app started by `open` from a
launchd job never becomes the active application: its window is drawn as one that is not in use,
and SwiftUI put off the changes that reshape the window, so the inspector did not close and the
picture taken of it was the picture before. Started directly, the same app is active and every
step lands. This is a property of how the app was started, not of the app: on this Mac, started
the same way from a session of the user, it is active.

## What the app says about text that was typed

A file with no Chinese in it is refused with a message, and a picture with no Chinese is refused
with a message, but text typed into the field with no Chinese in it used to leave an empty page
and say nothing. The empty page says "No text yet", which is not true of a reader who has just
typed something. `rebuild()` now says what was typed: nothing for an empty field, "No Chinese
characters were found in what you typed." when there is no Chinese in it, and nothing
otherwise. The last part matters as much as the first: the news of a file that was opened earlier
used to stay in the status while the reader typed something else.

The message is shown as soon as the first character without Chinese is typed, rather than when
the reader leaves the field. That is deliberate: the reader is told at once why nothing is drawn,
and the message goes as soon as there is Chinese to draw.

## What the canvas says when there is nothing to write out

The canvas can be empty in three ways: the field is empty, the text in it has no Chinese in
it, and the text is Chinese that the pinyin table has no reading for. It said "No text yet" in
all three, which is wrong of a reader who has just typed something, and the status line under
the field already said which of the last two it was. `WorksheetEmptyState` now says which it is,
and the words live in a value of their own so that they are tested: a view cannot be asked what
it says.

The third case is not a nicety. A text of Chinese that cannot be read would otherwise be called
a text with no Chinese in it, which is not true.

## The access to a file the reader picked

A file chosen in the open panel or in the file importer is security-scoped on iOS: the app has to
ask for access before it reads it. The app opened the URL it was handed without asking, so on a
phone a file from the Files app could be refused. `WorksheetSession.open(file:)` now asks
before it reads and gives the access back when it has finished, whether or not the file could be
read.

Asking must never stand between the reader and a file the app can already read: a URL inside
the app's own container needs no access, and the system answers "no" to such a request, so a
file that was not granted is read all the same. That is the part a test can bite on, together
with the order of the two calls, and it is why the access is a value of its own with a spy in
the tests rather than two calls in the middle of `open(file:)`.

Whether a file picked in the real panel opens on a real phone has not been seen: the panel
cannot be driven from a script. It is in `NEEDS_HUMAN.md`.

## A page bigger than the screen

A zoom is the size of the page against the paper it is printed on, so a page at actual size is
wider than a phone. It was drawn centred and cut off at both edges, and on the phone there was
no way to move it: the first character of every line was out of sight.

The scroll of the pages now moves both ways, and a page that is bigger than the room it is
drawn in is panned in a scroll of its own. In paged mode the scroll is only there when the page
does not fit: a page that fits is shown exactly as it was, so that a swipe still turns the page,
and a swipe is something no script can send, so a change to it could not have been seen. When
the page is zoomed bigger than the screen, a drag moves the page and the reader fits the page
again to turn it.

A step up from fit is taken from the page the reader is looking at, and not from the printed
page. The canvas tells the session the scale it fitted at (`fittedScale`); that scale is what
this window fits and is not a setting, so it is not saved. Until a canvas has fitted a page the
step is taken from the printed page, as it was.

## The camera prompt and the phone rounds

On the Simulator the camera button raises the system permission prompt, and nobody can answer it
from a script. A prompt that is left unanswered stays on screen after the app is reinstalled on
the same booted device, so the run after a run that ended on the camera step has that prompt over
every picture it takes. Each phone round therefore starts on a device that has been shut down and
booted again, and the camera step comes last in every script.

`swift test` hung when its tests ran in parallel, on the Air and then on this Mac as well:
several Vision readings at once left one of them waiting for an engine that never came back.
The same tests pass one at a time, and they pass in parallel when only one test reads a picture
at a time, so a gate in the tests does that and a plain `swift test` can no longer hang. The
app reads one picture at a time, so nothing in the app changes.
## The two reviews with fresh eyes

A first-time reader and a demanding designer were each asked to walk through the app from its
screenshots and its source, with no brief beyond "use it as a stranger would" and "sign it off
or do not". The reader said no; the designer said fail. Their findings are issues 32 to 43 in
`ISSUES.md`, and all of them are fixed.

Four things they asked for were not done, on purpose:

- **The paper stays white in the dark appearance.** The sheet is a lit object on a desk, which
  `DESIGN.md` and `AGENTS.md` both settle. A night mode is a feature, not a fix, and a reader
  who wants less light has the system's own controls.
- **"Paper" keeps its name.** The Mac prints on paper and the phone shares the same page as a
  PDF. `PDF page size` would be right on the phone and wrong on the Mac.
- **There is no "Go to Page…" dialog.** The bar under the page, First Page and Last Page cover
  the common cases, and a field that takes a page number in a menu is not something macOS menus
  do well. A reader who wants a page far away scrolls.
- **The status banner does not go away by itself.** A message that dismisses itself can go
  before it has been read, and a reader who comes back to the window later finds nothing. It
  has a dismiss button, and it goes when the next thing happens.

## The page follows the text size of the reader on the screen, not on the paper

The reading page is the printed page, and its sizes are the paper's. A reader who has asked the
system for larger text is asking for larger text on the screen, so the page is drawn larger for
them: a little above the large size, and up to twice as large at the largest accessibility size.
It is then moved around in the window, which already scrolls both ways.

None of this touches `WorksheetLayout.onPaper`: what comes out of the printer is the paper, and
the sheet on the screen is still cut the same way. `WorksheetTypeScale.multiplier(for:)` is the
whole of it, and a zoom the reader chose replaces it.

The sizes between large and the accessibility sizes do not exist on the Mac, where the system
text size stops at large. The multiplier is written so that it does not name them.

## A page that would be too small to read is drawn larger

On a phone the whole page fits at about 0.6 of its printed size, and the pinyin under each
character is then 8.8 pt. That is below the 11 pt that small text needs, and the pinyin is the
reason the app exists.

A page to read is therefore drawn larger until the pinyin is 11 pt, as far as the edges of the
canvas allow: the sheet may reach the edges of the canvas, and no further, so it is never cut
off. On the iPhone 17 Pro Max that is 10.8 pt instead of 8.8, and on a smaller phone the canvas
stops it sooner. The canvas also leaves 16 pt around the sheet instead of 40 pt when it is
narrower than 600 pt, which is a fifth of the width of a phone.

A worksheet is not raised: its squares are written in, and the whole sheet is what the reader
needs to see.

## The slider of the character size on the Mac

On the Mac a slider in a row of a grouped form is laid out in the column the form keeps for its
controls. In an inspector that column can be no wider than the knob of the slider, which is what
the designer saw: a control that could not be dragged. The slider is therefore drawn under the
Worksheet section on the Mac, where it has the width of the inspector, and in the row on the
phone, where a form has no such column. It is the same view in both places.

The test draws the real settings view at the three widths the inspector can take and measures
the track of the slider in the pixels; a mutation that puts the row back is caught.

## Where the reader is in the text

"Turn pages" showed one sheet and nothing else, so a reader could not tell a text of 151 pages
from a text of one, or turn a page when the page had been zoomed bigger than the screen. A bar
under the page now says `Page 4 of 151` and carries the two buttons that turn the pages. It is
shown in both ways of showing the pages, because a swipe is not something a reader can be
expected to discover, and only for a text of more than one page, which has nowhere else to be.

A sheet continued from a chapter is headed `第1章（2/3）` instead of `第1章（2）`: the old heading
made a short sheet look as though the text had been cut off.

## What the app says when something cannot be read

Every message now says what happened, what to do about it, and that the text on the page is
unchanged. The last part matters as much as the first: a reader who is told that a file failed
has no other way of knowing that nothing was lost.

Text typed with words in it that are not Chinese says so. The builder has always dropped them,
and dropping them in silence reads as losing them.

## The app starts with nothing on the page

The app used to open with eight characters of sample text in the field and on the page, under
the title "Untitled Document". A reader who does not read Chinese cannot tell sample text from
their own, and nothing said what the app was for. Both apps now start empty, and the empty canvas
says what the app does and names the controls that are on the screen of the platform it is on:
"the field at the top of the window" and "Open a file…" on the Mac, "the field at the bottom of
the screen" and "the photo button" on the phone.

A text also no longer names its pages after itself. A file that was opened printed its name as
the heading of every sheet, and the window title repeated it: `long · long（41）`.

## The window keeps the size it was given

A message under the page made the window grow: 1060 × 760 became 1060 × 1533, and
1060 × 2040 with a longer message, on a screen 923 points tall. The window's least size is
the least size of what it shows, and the message was measured at no width — one character
to a line — so its least height was the height of the whole message.

The message is capped at four lines, which is as much as the longest message needs at the
width of the window. `.windowResizability(.contentMinSize)` says the same thing from the
other side: the window is never resized to fit its content. That line alone did not stop
the growth; the cap did.

AppKit's window management is not reachable from `HanziCoreTests`, so this is checked the
way a person would check it: a scripted run on the Air from a fresh app state that makes
two messages appear, where every picture must be the size of the first; and the same run
with the cap taken out, where the window must grow again. It did.

## A page turned to is shown from its top, and from its leading edge

`scrollPosition(id:)` bound the scroll to the page the model named, and it did not follow
a change of content: after a text was chosen the canvas showed chapter 18 while the bar
said page 1 of 151. The canvas is now asked to show a page (`scrollRequest`,
`scrollTarget`), and it says which page is at its top through the frames of the sheets
(`WorksheetPageTops.pageAtTop`); the model follows the canvas and does not ask it to
scroll back. This revises the decision in `AGENTS.md` that named `scrollPosition`.

A page wider than the canvas — one the reader has zoomed, or one drawn larger for a reader
who has asked the system for larger text — is put at its leading edge. Centred, it is cut
off at both edges and the first character of every line is out of sight.

The scroll of sheets that are laid out as they come into view is an estimate until the
sheets around a page have been drawn, and it can land pages away. A page asked for is
therefore asked for again until its sheet is the one at the top.

## The canvas of the phone and the tablet holds the reader's place

A message in the bar under the page takes room from the canvas, and the scroll of the
sheets may then land somewhere else entirely: on the tablet a message took the reader from
page 150 to page 76, and a text chosen landed on page 8 instead of page 1.

While the canvas is laid out again, the page it reports is not followed — the reader did
not move, the canvas did — and the page the reader was on is asked for until the sheets
have settled. The canvas of the Mac is not held: it kept its place when the banner under
the page appeared in round 6.

## What the recogniser is told, and the picture of small characters

Vision's `minimumTextHeight` has no effect that can be seen on macOS 27 or on the iOS
Simulator: a line is read with it set to 1.0, which says that nothing should be read. The
setting stays, because it may matter on another version, and the request is now made in
one place that tests ask about, so that what the recogniser says it means is checked.

The picture of small characters is drawn at twice the resolution it was, with the
characters as small in the frame. What Vision is told is a fraction of the frame, so it is
the same picture as far as the setting goes; but at 36 pixels the recogniser of the iOS
Simulator cannot tell 鸟 from 乌 and reads the line with a confidence of 0.5, and at 72
pixels it reads every character on both platforms.
## At the end of the text the page being read is the last page

A canvas with no text left under its last sheet cannot put that sheet at its top: it has scrolled
as far as it can. Turning to the last page of a text then left the ask unsettled, and three and a
half seconds later the canvas was followed to the sheet that holds the top edge, so the page bar
went from `Page 151 of 151` back to `Page 150 of 151`, and the next message or zoom pulled the
canvas back a page.

At the end of the text the page being read is the last page. This revises the decision in
`AGENTS.md` that the page at the top of the scroll is the page being read: a reader who has
scrolled to the end of a text is reading its last page, not the tail of the page before it.

A page near the end that the canvas cannot put at its top — the page before the last one, when
the last sheet is short and the canvas is tall — is reported as the last page for the same reason.
The reader can scroll up to it, and the bar follows.

## A text that is chosen or typed is a canvas that has just been made

A text that was just chosen on the Mac was shown 207.5 pt below the top of its first page. The
canvas kept the scroll it had, and the scroll it was given when it was asked to show the page was
computed from sheets that were not there yet; asking again, once the sheets had been laid out,
did nothing. The page was at the top of the canvas and was not shown from its top.

A text that is chosen or typed now replaces the canvas with a new one
(`WorksheetSession.textGeneration`), which starts at the top of the text — where a new text is
read from. Laying the pages out again (a paper or a character size), a zoom and a page shown
another way keep the canvas: they are asks, and they were seen to work.

## A page is shown from its top, or as far as the text goes

The ask counted a page as shown when the page was at the top of the canvas, which is true
anywhere inside its sheet: a page 207.5 pt from where it was asked for counted as shown. The ask
now counts a page as shown when its sheet is at the top of the canvas, within a point
(`WorksheetPageTops.isShown`), or when the canvas has run out of text below and the page is in
sight — the one case in which the canvas cannot do what it is asked.

## The checks of round 8 that were wrong

The `GRID CHECK` of round 8 failed on the Mac and on the phone, and the app was right: the check
counted `index=72` while both scripts turn to `page 73`, which the harness turns into
`session.go(to: 73)`. The check now counts the index the scripts ask for.

The app-level mutations of round 8: `follow`, `grid` and `hold` were caught by the state of the
app, and `zoom` was caught by its picture — the page was shown from the middle of the page
before it. `retry` and `debounce` were missed: the scenarios the harness can drive do not tell
whether the canvas was asked again, or whether a page was followed before the canvas had stopped
moving, because the harness cannot scroll by hand. Both stay: the retry is what put a text that
was just chosen on its first page in round 7, and the 120 ms wait is what kept a message from
taking the tablet from page 150 to page 148. The retry is covered by the tests of the ask; the
120 ms wait has no test of its own, and that is in `NEEDS_HUMAN.md`.
