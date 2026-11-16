# Spider-Man power menu: the broken screen

Date: 2026-11-16. Status: approved by the user on 2026-11-16, with the two
changes below already written in (keys hold during the entrance; the figure is
committed).

## What it is and why

In Spider-Man mode the power menu stops being a ring over a dimmed desktop.
Spider-Man swings out of the monitor at you and breaks the screen. The broken
glass is the menu: six shards, one per action. It is the one screen in the
mode where the whole display joins in, so it should feel like an event, not a
restyled panel.

The Spider-Man mode spec left this screen as "builder's call, within the
look". This document replaces that line.

## Goals

- The real screen breaks: the shards show what was on screen when the menu opened.
- Spider-Man comes from behind the glass, in 3D, and is the cause of the break.
- The same six actions, letters, keys and hold-to-run as today. Nothing about
  what the actions do changes.
- Smooth on the user's machine (the test ran at the display's 144 frames a second).

## Non-goals

- Other modes: their power menu is untouched.
- Sound.
- A choice of suit for this entrance (it uses one picture).
- The lock screen, skyline overview and image borders (later rounds).

## What would make it a failure

- An action running without a full hold, or the hold feeling different from today.
- Text on the shards that can't be read against whatever was on screen.
- Fine cracks drawn across the black gaps between shards.
- A second mouse pointer frozen in the picture.
- The menu getting stuck open, or not closing on Esc.

## The look, as decided

Every item here was chosen by the user while watching `spikes/shatter/shell.qml`
(run it with `POSE=photo`), which is the reference for how it looks and moves.

**Opening**

1. A still of the focused monitor is taken, and the menu draws that still, so
   nothing appears to change.
2. Spider-Man's shadow appears small in the middle, behind the glass, hanging
   from a web that goes up off the top of the screen. It grows as he swings
   closer (about 0.7 s). The shadow is his own picture, darkened and blurred,
   so it matches what bursts out.
3. He breaks through the exact centre:
   - a white flash and a short shake of the whole screen;
   - a jagged black hole where he came through;
   - six jagged cracks from the hole's rim to the screen edges;
   - the six shards are thrown outward and tilt toward the viewer in
     perspective, then settle almost flat with black gaps between them;
   - side cracks branch off the main ones, fine cracks and broken rings
     surround the hole;
   - loose glass fragments fly out and toward the viewer.
4. He comes out feet first in full colour, straight at the viewer, staying in
   the centre, grows past the screen and fades (about 0.3 s).
5. The action names fade in on the shards.

**Style:** realistic glass, not comic ink. Thin light cracks, a soft sheen
across each shard, see-through fragments, no "KRAK!" word, no thick outlines.

**The figure:** the user's picture, committed as
`modes/spiderman/art/leap.png` (feet first at the camera, both hands on the
web above his head). The pixel sprites, the video
leap and a perspective tilt on the figure were all tried and rejected.

**The six shards.** Clockwise from the top: Lock, Suspend, Hibernate, Shut
down, Reboot, Log out. That is the same order as today's ring, so the arrow
keys keep their meaning. Each shard shows the action's name and its letter.

**Selecting:** the selected shard lifts slightly outward and gets a yellow
edge. It keeps its picture; it does not turn red.

**Holding**

- Mouse: a spider-web of cracks grows from the pointer, across that shard only.
- Key: the cracks grow from the hole's rim into that shard.
- The cracks are the progress display: they reach the shard's far side as the
  hold completes. Letting go early pulls them back.
- At a full hold the shard drops out of the screen, leaving black, and the
  action runs.

**Closing without choosing:** the shards pull back together, the cracks close,
and the screen is whole again.

## How it gets built

The user handed the how to me; these are my calls.

### Approaches

1. **The mode supplies the power view (chosen).** `ModeDef` gets one new key,
   `powerView`, a component that replaces `Ring`. `PowerScreen` keeps all the
   logic it has now (keys, selection, hold timer, running the action, focus,
   closing) and loads either `Ring` or the mode's view. This is the pattern
   `workspaceSwitch.overlay` already uses for the swing. One hold
   implementation, so the hold cannot drift between modes.
2. **Choreography and frames only.** Restyle the ring with the existing
   `power` choreography kind and frame roles. Rejected: those can move and
   skin a panel, but cannot cut a picture of the screen into shards.
3. **A separate Spider-Man power component.** Rejected: it would copy the
   hold and run logic, and the two copies would diverge.

### Parts

- **`core/ModeDef.qml`**: `powerView` (a `Component`, unset means `Ring`).
- **`components/power/PowerScreen.qml`**: loads the view through a `Loader`.
  The view's interface is what `Ring` has today: `selected`, `holding`,
  `progress` in, and `hovered(index)`, `pressed(index)`, `released` out. Three
  additions:
  - `shown` (in): true while the menu is open, so the view can play its
    opening and closing;
  - `ran` (in): the index that just ran, or -1, so the view can drop that shard;
  - `fullScreen` (a property of the view): when true the view fills the
    window and `PowerScreen` draws no dim and no scrim behind it.
- **`modes/spiderman/Shatter.qml`** (new): the view. Takes the still, draws
  hole, shards, cracks, fragments, labels and the figure.
- **`services/lib/shatter.js`** (new): the geometry, with no drawing in it:
  the hole's rim, the six main cracks, each shard's outline, the fine cracks
  inside one shard, the hold cracks from a point, which shard a point is in,
  and where a shard's label goes. Tested by `tests/tst_shatter.qml`.
- **`modes/spiderman/ModePack.qml`**: sets `powerView`.

### Behaviour details

- **The still.** A Quickshell `ScreencopyView` of the focused monitor,
  captured once, drawn through a layer so the shards can be filled with it
  (`ShapePath.fillItem`). The menu shows nothing until the still has arrived.
  If no still arrives within a short wait, the shards are drawn as plain dark
  glass and everything else works the same.
- **The mouse pointer** must not be in the still. In the test,
  `paintCursor: false` did not remove it. Finding out why, or hiding the
  pointer for the capture, is part of the build.
- **A frozen picture.** A playing video stops in the still while the menu is
  open. Accepted.
- **Running the action.** The action runs at the moment the hold completes,
  exactly as today. The shard dropping out is the menu's exit animation; it
  does not delay the action.
- **Holding during the entrance (the user's decision).** A key hold counts
  from the moment the key goes down, even while the entrance is still playing:
  the hold timer starts at once, and the action runs when it is full, whether
  or not the entrance has finished. If it finishes first, the entrance is cut
  short. The hold cracks are drawn as soon as there are shards to draw them
  on, already as far along as the hold is. The arrow keys, Enter and Space
  work during the entrance too. The mouse selects and holds only once the
  shards have settled (about 1.2 s after opening). Esc closes at any time.
- **Closing with the mouse:** a click on the hole. Esc and a click on another
  monitor work as today.
- **The hint text** that today sits in the ring's middle ("Hold a letter",
  "Keep holding") moves to a small caption at the bottom centre, in the mode's
  caption style.
- **Readable labels.** Each shard's picture is darkened a little, and the
  label has a dark outline, so it reads over a white document as well as over
  a dark terminal.
- **Cracks stay on glass.** Every fine crack belongs to one shard and is
  clipped to it, so none crosses a gap. The crack pattern varies a little each
  time the menu opens; which shard is which action never varies.
- **The web** ends in his hands, where the picture already has him gripping
  it. In the test the join was rough; getting it right is part of the build.
- **The figure's file** is committed at `modes/spiderman/art/leap.png`
  (742 x 1067, background removed), at the user's request.
- **The `figureChance` setting** does not apply here: he is the cause of the
  break, so he always appears.
- **Timings** start from the test's values (0.7 s approach, 0.3 s fly-past,
  shards settled by about 1.2 s) and are the builder's to tune by eye.
- **Monitors:** the focused monitor only, as today.

### Left to the builder

- Exact crack shapes, counts and widths, within "realistic, none over the gaps".
- Exact timings and easing.
- How the still is cut into shards, if `fillItem` turns out to have a problem
  the test didn't show.
- The closing animation's details.

## Testing

- `tests/tst_shatter.qml`: the shards cover the screen with no overlap; every
  point maps to exactly one shard or the hole; the order is clockwise from the
  top; fine cracks stay inside their shard; hold cracks grow with progress;
  label positions are inside their shard.
- `tests/tst_power.qml` keeps passing unchanged.
- A test that `PowerScreen` uses `Ring` when the mode sets no `powerView`.
- By hand, with `VESTA_POWER_COMMAND`, `VESTA_LOCK_COMMAND` and
  `VESTA_SLEEP_COMMAND` set so nothing touches the real session: open, select
  with mouse and keys, hold and release early, hold to the end for each
  action, hold a letter from the first instant of the entrance, close with Esc and with a click on the hole, over a light and a dark
  screen, and in Normal mode to confirm the ring is unchanged.

## Docs to update

`docs/components/power.md` (modes can replace the view), `docs/core.md`
(`powerView`), `docs/modes/spiderman.md` (the broken-screen menu), and the "Power screen" line in
`docs/superpowers/specs/2026-11-09-spider-man-mode-design.md`.

## Reference material

- `spikes/shatter/shell.qml`: the look and motion (`POSE=photo`, `SLOW=3` for
  slow motion). Throwaway; none of it is kept as product code.
- `docs/superpowers/mockups/2026-11-15-spiderman-power-shatter-v3.html`: the
  menu behaviour on top of the break (labels, yellow edge, cracks from the
  pointer, the shard dropping out, closing).
