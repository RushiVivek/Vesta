# Visitor: a figure that drops in now and then

A new component, `components/visitor`: every minute there's a chance the
current mode's figure drops in over the screen for a few seconds, then
leaves. Spider-Man mode is the first mode with a visitor: Spidey drops
upside down on a web, hangs, waves, and reels back up. Other modes may add
their own visitor or leave it out.

## Why

It's ambient fun that makes the mode feel alive. It isn't tied to anything
the user does.

## Goals

- **When:** once a minute, roll the dice. With chance `x` (a setting), a
  visit starts. At the 10 % default that's about one visit every 10
  minutes, at random.
- **Where:** on top of windows, on the focused monitor. A fullscreen window
  hides him, the same as the bar and the phone dock (layer-shell `top`
  layer; Hyprland draws fullscreen windows above it).
- **Spider-Man's visit** (Cosmic Invasion `Selectscreen*` frames, all drawn
  upside down on a web):
  1. At a random x, between 10 % and 90 % of the screen width, he drops
     out of the bar (or the top edge) upside down, until the top of his
     web stub sticks to it. Frames: the `Selectscreenstart_00–11` loop.
  2. He hangs and sways (same loop) for about 2 s.
  3. His eyes go wide and he waves (`Selectscreen_00–11`, once), then hangs
     a moment more.
  4. He reels back up into the bar (or the top edge) and is gone.

  The whole visit takes about 6–8 s, divided by Motion speed.
- He uses the user's chosen pack, skin and size (`switchFigure`,
  `switchSkin`, `switchSize`): every Cosmic skin works.
- Clicks and the pointer pass straight through him. He never takes focus.
- **Setting:** "Visits" in Settings → Look, a slider from 0 (off) to 50 %
  per minute, default 10 %, stored as `Settings.visitChance` (0–0.5). It's
  shown when the current mode has a visitor and its figures are built. If
  the picked pack has no hanging frames (Luka), the row says so.
  `visitChance` is independent of the existing "Shows up on panels"
  (`figureChance`): one is about panels, the other about visits, and each
  row says which. *(Claude's call.)*

## When he never comes

- The current mode has no visitor (Normal, Debug).
- Reduce motion is on, or the chance is 0.
- The picked pack's `frames.json` has no `hang` role (Luka), or no figures
  are built at all. There's no web-only fallback for visits: a bare web
  dropping in means nothing.
- A visit is already playing.
- The focused monitor's active workspace has a fullscreen window
  (`hasfullscreen`). He'd be hidden anyway; skipping also keeps the window
  unmapped, so a fullscreen game keeps direct scanout. *(Claude's call.)*
- A workspace switch animation is playing. If a switch starts during a
  visit, he reels up early (a quick ReelUp from where he is), so there are
  never two Spider-Men on screen. Panel drop-ins are left alone: they're
  short, and a shared "figure busy" signal isn't worth it. *(Claude's call.)*
- The user has had no input for over a minute: away, screensaver, or
  locked. Darwan's lock covers every layer anyway; this also stops rolls
  nobody would see.

## Non-goals

- The Spider-Man lock theme. That's the next project, a Darwan theme.
- Visits on every monitor at once, or on a monitor other than the focused
  one.
- Reacting to the pointer (clicking him, hovering).
- Any visit in Normal or Debug.
- Hang frames for the Luka pack.

## Anti-goals

- Getting in the way: no focus, no input taken, no visit over a fullscreen
  window.
- Costing anything between visits: the window is mapped only while he's
  drawn (as with `SwitchStage`), so fullscreen games keep direct scanout.
- Sprite art in git (unchanged rule: only `packs.json` descriptions and the
  builder).

## Approaches (user picked A)

- **A. A generic visitor component, with the mode supplying the moves.**
  `ModeDef.visitor` holds the mode's list of `SpriteMove` components.
  `components/visitor` owns the minute roll, the never-come checks, the
  window and playing the moves with the existing `SpriteLayer`. Spider-Man
  supplies only its four moves and the builder roles. This matches the
  sprite engine's rule (each animation reusable by other modes, e.g. Iron
  Man), so another mode's flyby is just new moves.
- B. A Spider-Man-only overlay inside `modes/spiderman`. Rejected: mode
  packs can't open windows, so core would need a hosting hook anyway. That
  ends up as A with the logic in the wrong place.
- C. A separate script driving its own window. Rejected: it would duplicate
  skin, size, mode and idle handling.

The user asked for the visitor to be its own component, which some modes
add and some don't.

## The design

### Core

- `ModeDef.visitor: undefined`. Set: a list of `SpriteMove` Components
  played in order. `null` / unset in Normal means no visitor (resolve via
  `Mode.resolved("visitor")`, as with the other keys).
- `Settings.visitChance` (real, default 0.1; clamped to 0–0.5 when read).
  Documented in `docs/core.md` with the other keys.
- `frames.json` may carry `roles.hang` (list of frames) and `roles.wave`
  (list of frames). Readers ignore roles they don't know, so nothing else
  changes.

### `components/visitor` (new; added to `ALL_COMPONENTS` and the installer)

- `Main.qml` (a `Scope`):
  - A 60 s repeating timer. Each tick calls a pure
    `canVisit(state)` from `components/visitor/lib/visit.js`, then
    `Math.random() < chance`, and starts a visit if both hold. `canVisit`
    covers the never-come list.
  - Idle comes from Quickshell's `IdleMonitor` (60 s timeout): no rolls
    while idle.
  - The focused monitor comes from `Hyprland.focusedMonitor`. Figures come
    from the shared `Figures` source, refreshed at the start of each visit
    (picks up a rebuilt pack, as the switch does).
  - IPC: `qs -c vesta ipc call visitor visit` forces a visit now, skipping
    only the dice (all other checks still hold). It's for live checks.
- `Visitor.qml`: per screen, a `LazyLoader` + `PanelWindow` like
  `SwitchStage`, but `WlrLayer.Top`, namespace `vesta-visitor`, keyboard
  focus none, `mask: Region {}`, full screen, `ExclusionMode.Ignore`, and
  visible only while busy. It plays the move list on a `FrameAnimation`
  clock (× Motion speed) with `Sp.advance` and draws each pose with
  `SpriteLayer`.
- Move context `c` (subset of the existing one): `w, h, topInset` (under a
  top bar, else 0), `x` (this visit's web x), `scale`, `roles`, `metric(n)`,
  `rotate`, `t0`, `start`. Poses are the existing `SpriteMove` pose shape.
  No `lines`: the web is the frame's own stub.

### Spider-Man

- `modes/spiderman/visit/`: `VisitDrop`, `VisitHang`, `VisitWave`,
  `VisitReelUp` (one `SpriteMove` each), and `ModePack.visitor: [VisitDrop,
  VisitHang, VisitWave, VisitReelUp]`. They're prefixed because `hang/`
  already has `Hang` and `ReelUp`, imported unqualified.
- `packs.json` (cosmic): `hang` = `Selectscreenstart_00…11`, `wave` =
  `Selectscreen_00…11`. The builder copies them for every skin.
- **Hanging height (user's call):** the frames already have a short web
  stub drawn above his feet. No extra web line is drawn. He hangs so the
  top end of that stub sticks to the bottom edge of a top bar, or to the
  screen's top edge when the bar isn't at the top (`topInset` = 0). The
  stub's top end is the topmost visible pixel of the frame (the builder
  keeps the stub when it crops). Use it as the anchor (the frame's `hy` = 0
  for `hang`/`wave` frames, or a fixed offset; builder's choice).
- Dropping in and reeling up, he slides down out of the bar (or the top
  edge) and back up into it. The drawing is clipped to below `topInset`,
  so he never shows over the bar.
- If a workspace switch starts mid-visit: the visitor listens to
  `WorkspaceLead.leadStarted` and jumps to a short reel-up from the
  current pose.

### Tests

- `tst_visitor.qml`: `canVisit` for each never-come case (including
  fullscreen and a switch playing), and a switch mid-visit ending it early. The moves: he
  starts hidden above `topInset`, his stub's top sits at `topInset` while
  hanging and waving, he ends hidden above `topInset`, and the total time
  scales with Motion speed. The component: a forced visit makes the window
  busy, and it's not busy once the moves end.
- `sprites_build_test.sh`: the cosmic fixture gains `Selectscreen*` frames,
  and `roles.hang` / `roles.wave` are checked.
- Live: run the builder, install, and force a visit by IPC. Check that he
  shows on the focused monitor, under a fullscreen window he doesn't, and
  in Normal nothing happens.

## Left to the builder

- Exact move timings within the 6–8 s budget, and the drop and reel-up
  easing.
- Where the drawn web joins the frame's stub (anchor point in `frames.json`
  or a fixed offset), as long as it reads as one line.
- Whether the web draws over or under the bar (both on the top layer).
- The Look row's exact wording.
