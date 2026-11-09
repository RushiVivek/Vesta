# Spider-Man mode: the phone

Part of the Spider-Man mode (`2026-11-09-spider-man-mode-design.md`); this
comes after round 2 (the comic look on every part) and before round 3 (the
swing).

## Why

After round 2 the phone wears a red comic case and Comic Neue. Everything
inside it still looks like a generic phone: rounded pastel app icons, a soft
grey music strip, a thin clock, plain white status and nav icons. The user
wants it to look "straight out of Spider-Man". They picked option **A, comic
page** from three mockups (A comic page, B web & mask, C Daily Bugle). The
mockup is
`.superpowers/brainstorm/3112301-1794212647/content/phone-style-v2.html`.

## Goals

The phone in Spider-Man mode, over the user's wallpaper (see below):

**Home screen** (same placement as today and as the mockup: time, date and
weather, music, then a 4-across app grid)
- **Time:** a yellow caption box tilted a couple of degrees, ink outline, hard
  shadow, the time in big red Bangers with an ink outline.
- **Date and weather:** one white inked box under it, in capitals.
- **What's playing:** a white speech bubble with a tail: cover, title, artist,
  play/pause and next. A click still opens Music.
- **App icons:** square inked tiles with a hard shadow, red, blue and yellow
  in turn (as in the mockup), the app's glyph in white (ink on yellow).
- **Number keys:** a small yellow starburst with the number in Bangers, on
  the tile's top-right corner.
- **App names:** each on a small white tag in ink capitals, so they read on
  any wallpaper *(Claude's call, user approved)*.

**Status bar:** a black strip across the top, bold white time, wifi, battery.

**Navigation bar:** a black strip; the buttons are small white inked squares
edged in yellow. The Home button's glyph is a spider *(Claude's call, user
approved)*.

**Key hint line** ("1–9, 0 open an app" and each app's keys): a small caption
box.

**Apps inside the phone** (Music, Clock, Calendar, Weather, Notes, Gallery,
Camera, Clipboard, Calculator, Phone/KDE Connect):
- Headings in the mode's heading style (Bangers).
- Buttons, tabs, chips, switches, steppers and text fields as the comic
  controls the user already picked for Settings (white inked boxes, yellow
  when on or a main action).
- The alarm/timer ring popup as a yellow alert box.

**Normal mode:** looks exactly as it does today.

## Non-goals

- No change to what the phone does: apps, keys, pinning, IPC stay as they are.
- No new layout for the home screen; only how its parts are drawn.
- No web/swing motion for the phone here (that's the later rounds).

## Anti-goals

- Text that can't be read on a busy or dark wallpaper.
- Any `if (mode === "spider-man")` in the phone's code.
- Normal's phone changing at all.

## Decided by the user

- **Option A, comic page.**
- **The wallpaper stays** behind the home screen (no comic paper). The user
  plans to set a Spider-Man mask picture as the phone's own wallpaper
  (Settings → Phone already allows it). So every part on the home screen sits
  in its own box and must read on any picture.

## Constraints (from the mode's spec, unchanged)

- The look comes from the mode through the frames seam (`ModeFrame` roles,
  `docs/core.md` "Frames: how things are drawn"); components stay generic and
  Normal's frames draw today's look exactly.
- New roles are added to `FRAME_ROLES` (`core/lib/modes.js`), drawn plainly by
  Normal's `Plain.qml`, and by Spider-Man's own frames.
- `tests/frames_test.sh` must still pass; the phone's parts get covered by the
  frame tests the way round 2's were.
- Live-test rules: one `qs -c vesta`, `./install.sh --no-deps`, keys only into
  known targets.

## Left to the builder

- Which existing roles to reuse (e.g. `bubble` for the music strip, `control`
  for the apps' buttons, `device` already draws the case) and which to add
  (the time caption, the app tile, the number badge, the black strips).
- How a mode picks the tile colour (in turn by position, as the mockup shows,
  or from the app's tint), as long as Normal keeps each app's own tint.
- How the tilt is expressed so Normal stays untilted.
- Exact sizes, stroke widths, starburst shape, the spider glyph.
- Which apps need more than their shared controls converted.
