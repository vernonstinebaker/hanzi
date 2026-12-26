# NEEDS_HUMAN.md

What the unattended run could not do, and what a person has to do or decide. Nothing here is
a defect in the app: it is work that needs a hand, an eye, or a device the run did not have.

## Needs a device or a person at the screen

| What | Why it was not done |
| --- | --- |
| The camera, on a phone | The app asks for the camera before it opens it, and on the iPhone 17 Pro Max Simulator the system prompt came up with the app's own words under it. Nobody can answer that prompt from the run, so what happens after it — the camera itself, a photographed page read end to end, and the alert that offers Settings when the camera has been refused — needs a person. A phone is here now (`vdsiPhone`, a development build of Hanzi installed on 26 December 2026), and the prompt still has to be answered by a person. |
| The photo library | The phone's photo picker was never opened: the harness hands the app a picture directly. |
| The open panel, on both apps | The file open panel was not driven. Files were opened by path through the same code the panel calls, so what the panel offers (and the types it lists on each platform) has not been looked at. The app now asks for the access a picked file needs and gives it back (`FileAccess`), which is tested with a spy, but whether a file picked in the real panel opens on a phone has not been seen. |
| Printing | Neither machine used for the rounds had a printer available; the MacBook Air has none at all. The system print panel, Page Setup… and a sheet of paper coming out of a printer were not seen. The PDF that Share writes is drawn by the same code and was checked. |
| A finger on the keys and on the screen | The Mac harness sends key equivalents through the real menu bar, and the phone harness sets the state of the app directly. No person pressed ⌘= or swiped a page, so the feel of the page-turn swipe and of the scroll is unjudged. |
| The page bar while the canvas is laid out again | The app follows the page at the top of the canvas only once the canvas has stopped moving (120 ms). The scripted runs cannot scroll by hand, so a run with that wait taken out looks the same as a run with it: whether it is needed has not been seen in the apps. It stays because the defect it was written for was seen in round 7, where a message that took another line took the tablet from page 150 to page 148. A person scrolling by hand while a message appears under the page would settle it. |
| VoiceOver | The accessibility labels are tested as strings. Nobody has listened to them with VoiceOver in either app. |
| Reduce Motion | The system setting was not changed on either machine, because changing a system setting is out of bounds for the run. The reduced-motion path is covered by tests of `WorksheetMotion.pageTurn(reduceMotion:)` only. |

## Needs a decision

| What | The question |
| --- | --- |
| Pinch to zoom on the phone | The phone and the tablet have a Zoom section in Page Setup instead of a pinch gesture, because a pinch on the page would fight the swipe that turns the page. Should a pinch zoom the page, and if so which gesture wins? |
| Shipping | No team ID is committed; `Config/Local.xcconfig` holds it and stays out of the repository. A development-signed Debug build is installed on `vdsiPhone` (26 December 2026): it stops launching when its provisioning profile expires and has to be built and installed again from this Mac. Whether Hanzi goes to the App Store or to TestFlight is still a decision. |

## What the run did instead

The real apps were launched on both platforms and driven by a debug-only harness: on the Mac
it sends the real menu key equivalents and draws the real window into a picture; on the phone
and the tablet it sets the state of the app and the picture is taken from the Simulator. The
states were read back from the running app as well as looked at in the pictures. What that
cannot show is listed above.
