# Spider-Man mode: last round (entrances and thwip)

Date: 2026-11-27. Parent spec: `2026-11-09-spider-man-mode-design.md`.

## Why

Spider-Man mode must restyle everything on screen; nothing may look left over
from Normal. Three screens still open and close with Normal's motion (the app
grid, the phone, the wallpaper picker), and the mode's one sound (the "thwip"
when a web fires) was never built. This round closes both, and with them the
mode's "Not yet" list (`docs/modes/spiderman.md`).

## Goals

- The app grid, the phone (centre stage) and the wallpaper picker each get a
  web-style entrance and exit in Spider-Man mode.
- A subtle thwip plays on the mode's big moments.
- Settings gets the long-deferred **Mode sounds** row: on/off and volume.

## Non-goals

- No layout changes to the grid, phone or picker; only how they arrive and
  leave.
- No sounds anywhere else, and no other modes' sounds.
- The docked (pinned) phone keeps its current motion *(Claude's call: it's
  docked at the side, not pulled toward you; can follow later)*.

## Anti-goals

- A sound that wears thin. The user flagged maddening sounds as the main risk:
  thwip only on big moments, never on repeats, one click to turn off.
- Anything that delays opening. The entrances play while the screen is
  already usable; keys work at once, as today.

## Decided with the user

### App grid: splash page (mockup A)

A red-and-yellow halftone burst grows from the screen centre, the **THWIP!**
word pops, then the grid panel slams in a little larger than full size and
tilted a few degrees, overshoots and settles flat. Closing plays it in reverse
(the panel shrinks and tilts away, the burst collapses) *(reverse: Claude's
call)*. The dim backdrop fades as today.

### Wallpaper picker: caught in a web (mockup A, fast fade)

A web net is shot across the screen from its centre; the wallpapers spring
in from small to full size, stuck to it, with **THWIP!**. The net fades out
about 0.3 s after the wallpapers land (the user: "the fade is fast enough"),
so the picker looks as it does today once it's open. Closing: the wallpapers
shrink back toward the centre and fade, no net *(Claude's call)*.

### Phone: yanked out from behind the screen, tumbling (B)

The user's idea: the phone starts small, as if far behind the screen, and is
pulled toward you until it's full size. Chosen variant: one web runs from
below your view (bottom centre, off-screen) to the phone and yanks it; the
phone **tumbles** as it flies at you (turning on its vertical and screen axes)
and rights itself just as it arrives, with a small overshoot; then the web
drops away. **THWIP!** as the web fires. Closing plays it backwards: it's
pulled back into the screen, tumbling, and shrinks away.

### Repeats and special cases (decided with the user)

- **Tab between the spotlight and the app grid** is not an entrance: the two
  swap with the normal (Normal mode's) motion, no splash, no thwip. The
  splash plays only when the launcher opens straight into the grid (and its
  exit only when the launcher closes from the grid). The choreography learns
  this through its `reason` (`core/Choreography.qml` already has one); the
  launcher sets it when the view flips.
- **Quick close and reopen** of the grid, phone or picker: the entrance plays
  every time, but a thwip within about 1.5 s of the last one stays silent
  (the player's cooldown, across all thwips).
- **Pinning and unpinning the phone** (centre ↔ dock): no tumble, no thwip;
  the phone moves to and from the dock as today. The yank from behind the
  screen plays only when the phone opens or closes in the centre.

### Sound: big moments only (option A)

Thwip plays on:
- a keyboard workspace swing's web shot (the moment `WebShot` already marks
  with `thwipAt`); not on quick repeated presses (they have no windup and no
  THWIP today);
- the three new entrances above (when the web fires, with the THWIP! word).

Never on panels hanging, notification bubbles, the OSD, closings or repeats.

### Playback: `pw-play` (approach A)

Each thwip runs `pw-play --volume <v> <file>`, the same way `services/Alarms.qml`
already plays sounds. It follows the default output device. A few tens of ms
of process start-up delay is accepted; if it's noticeable in testing, only the
player file changes (to QtMultimedia's `SoundEffect`).

## Approaches considered

- **Entrances:** one sensible way: the components already declare their kind
  (`appgrid` in `components/launcher/AppGrid.qml`, `phone` in
  `components/phone/PhoneCentre.qml`, `picker` in
  `components/wallpaper/PickerWindow.qml`) and the pack maps kinds to
  choreographies (`choreographies` in `modes/spiderman/ModePack.qml`). Hard-
  coding motion in the components would break the rule that looks come from
  the mode.
- **Sound:** (A) `pw-play` per sound: picked; nothing new, proven by Alarms.
  (B) QtMultimedia `SoundEffect`: preloaded and instant, but one more Qt
  module and fussier on some setups. Kept as the fallback.

## Design

### Entrances

Three new choreographies in the Spider-Man pack, mapped in
`choreographies` as `appgrid`, `phone`, `picker`. Each plays an entrance when
shown becomes true and its exit when false, following the existing
choreography contract (see `docs/core.md`, `core/Choreography.qml`), and like
every choreography they're skipped under Reduce motion and scaled by Motion
speed. No Spidey sprite in these *(Claude's call: the moments are the web,
not the figure)*. Webs use the inked style already used by the mode (white
strand, black outline).

The tumbling pull needs perspective (a 3D rotation and a depth scale). Qt
Quick's `Rotation` with an axis and scale give this; the swing spike already
used `Rotation` axis x for perspective.

What moves, per screen *(Claude's calls, keeping "no layout changes")*:
- **App grid:** the search field and the icon grid are wrapped in one
  invisible item that slams in and tilts; no visible frame is added. The dim
  fades as today.
- **Picker:** the carousel/strip of wallpapers springs in as one block (the
  choreography's `body`), matching the mockup; the full-screen backdrop and
  the top bar just fade. Works for both picker styles (slices and cards).
- **Phone:** the phone body (case and screen) is the `body`.

Screenshots and recordings close the centre phone and wait for it to be gone
(`PhonePanel.outOfWay`). For those the phone leaves at once, no tumble
*(Claude's call: a shot shouldn't wait on an animation)*, again through the
choreography's `reason`.

Lingering: exits must finish before the window unmaps; the pack's `lingerMs`
(1200 ms) already covers this. Entrance/exit lengths: about 450–600 ms in,
350–450 ms out *(Claude's call; tune live)*.

### Sounds

- **Pack:** the mode lists its sounds by name, e.g. `sounds: { thwip:
  "thwip" }` on `ModeDef`. Files live outside the repo (they belong to their
  makers), in `~/.local/share/vesta/sounds/<mode>/` (`Paths.dataDir`), any of
  `.oga`, `.ogg`, `.wav`, `.flac`.
- **Player:** one small service owns playing: `play(name)` looks the name up
  in the current mode, and plays nothing if within the 1.5 s cooldown, sounds
  are off, the output is
  muted (`Audio.muted`) or the file is missing. Missing files are silent and
  not errors. Reduce motion doesn't silence it (sound isn't motion), but with
  Reduce motion the entrances don't play, so only the callers that still run
  can thwip.
- **Callers:** the swing's web shot and the three entrances call
  `play("thwip")` at the moment the web fires.
- **Settings:** two new keys, `modeSounds` (bool, default on) and
  `modeSoundVolume` (0–1, default 0.5 *(Claude's call: "subtle")*), shown in
  Settings → Look as a **Mode sounds** switch and a volume slider (slider
  disabled while off). `docs/components/settings.md` drops the "deferred"
  line.

### The clip

The code ships first and is silent without a clip. Then, as the plan's last
step (a checkpoint with the user), Claude finds two or three free clips
(freesound.org, CC0 preferred; CC-BY is fine since the file never enters the
repo) for the user to listen to; the chosen one is trimmed short and put in
the local folder. The repo's `install.sh`/docs explain where the file goes, the same
way the sprites are documented. Without it the mode is silent and nothing
else changes.

## Left to the builder

- Exact timings, burst size, tilt angles, tumble angles, overshoot.
- Where the sound service sits (core vs services) given which layer may read
  `Audio`.
- Whether the entrances share helpers with `hang/` (e.g. web drawing).
- Tests: follow the repo's pattern (qmltestrunner via `scripts/test.sh`,
  `tests/frames_test.sh`), covering at least the sound guard (off, muted,
  missing file, unknown name) and that the three kinds map to choreographies.

## Done when

- In Spider-Man mode, opening and closing the app grid, phone (centre) and
  picker plays the chosen entrances; Normal is unchanged.
- Thwip plays on keyboard swings and the three entrances, at the Settings
  volume, and not when off, muted, or without the file.
- `docs/modes/spiderman.md` describes all of it and its "Not yet" section is
  gone.
