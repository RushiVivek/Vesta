# Spider-Man skyline overview — design

Round 5 of Spider-Man mode (main mode spec:
`2026-11-09-spider-man-mode-design.md`, "Overview" row and "A mode can also
replace a whole view"). Follows the shatter power menu
(`2026-11-16-spiderman-power-design.md`), which added the first whole-view
hook, `powerView`.

## Intent

In Spider-Man mode, SUPER+TAB opens a dusk New York skyline instead of the
focus view's vertical strip. Each workspace is a building with its live
picture on a big glowing screen, like the displays in Times Square. You pick
one, Spidey swings to it, and you land there.

**What it's for (the user's words):** mostly jumping to a workspace,
sometimes shifting a window. So the workspace is the main thing you pick;
windows need to stay visible and pickable, but can be smaller than the
focus view's 56 %-of-screen cards.

## Goals

- The focus view in Spider-Man mode is the skyline; every other mode keeps
  today's strip, unchanged.
- Jumping to a workspace is quick by keyboard, wheel and mouse.
- Windows can still be picked, opened, moved to another building (keys and
  drag), and a new workspace made between two buildings, as today.
- The look is the mode's comic look (ink outlines, halftone, Bangers
  numbers, palette from the ModePack), dusk sky.

## Non-goals

- The grid view and Alt+Tab: unchanged here (they already wear the comic
  look through ModeSurface).
- Other monitors: the skyline shows the focused monitor's workspaces only,
  as the focus view does.
- Image borders: the next task, separate.

## Anti-goals

- Switching to a workspace never waits for the swing: input never waits for
  animation (main spec). The switch is asked for exactly when it is today.
- No duplicated overview logic: keys, selection, Hyprland commands, the
  workspace list, live pictures and drag stay in the shared overview code.
- No `if (mode === "spider-man")` in `components/overview`.

## Approaches

1. **Split the focus view so a mode supplies only the layout** (picked).
   `FocusView.qml` keeps the window, keys, workspace list, pictures, drag and
   wheel; the strip's layout and drawing become a replaceable part, chosen
   through a new ModeDef hook, as `powerView` is. Costs a careful refactor of a
   working 375-line file; matches the spec and gives later modes their own
   overviews.
2. Copy the focus view into the mode as a whole new window. Fast and can't
   break today's view, but duplicates ~300 lines of wiring; the spec rules it
   out.
3. Teach the strip a horizontal layout plus per-card options. Bolts the
   buildings, varied screen heights, the half-built empty building and the
   swing-and-zoom exit onto the strip for one mode.

The user picked 1.

## What the user decided

- **Screens on the buildings, Times Square style** (mockup
  `.superpowers/brainstorm/…/skyline-v2.html`): each workspace's live
  picture is a glowing screen on a building's face, **not always at the top**:
  heights and positions vary between buildings.
- Approved as proposed (Claude's proposals, accepted together):
  - Each building's height and screen position are **fixed per workspace
    number**, so workspace 2 is always the same building.
  - The **selected** building: the yellow ring (palette accent) around its
    screen and Spidey perched on its roof.
  - A **ticker** under the selected building's screen names its apps
    (`FIREFOX · KITTY`), to tell windows apart when pictures are small.
  - The **spare empty workspace** at the end is a half-built building with a
    blank screen frame.
  - **Webs** join neighbouring rooftops (decoration).
  - **Picking** a workspace: Spidey swings along the webs to that building,
    then the view zooms into its screen and closes.
  - 3–5 workspaces (the usual) fit on one 1920×1080 screen; with more, the
    skyline slides sideways to keep the selection on screen.
  - **Keys go sideways:**

    | Key / action | Does |
    |---|---|
    | ← / →, h / l, the wheel | select the workspace left / right |
    | Tab / Shift+Tab | pick the next / previous window on it (wraps) |
    | Shift+← / Shift+→ | move the picked window to the building left / right |
    | Alt+← / Alt+→ | new workspace before / after the selected one, with the picked window |
    | Enter, click a building | go there |
    | click a window on a screen | go to it and focus it |
    | drag a window onto another building / into the gap between two | move it there / new workspace there |
    | hover a window on the selected building | pick it (pointing never selects another building: `hoverSelects: false`, the user's call) |
    | Esc, or the open command again | close, back where you were |

## Constraints (from the code)

- `components/overview/FocusView.qml` today is both the window and the
  strip: `OverviewControl` (keys, selection, `go`/`openWindow`/`cancel` with
  the 60 ms after-close dispatch), the `ids` binding, the hand-synced
  `cards` ListModel, `WindowStills`, `WindowDrag` (with `cardAt`, `gapAt`,
  `layoutKey`), the edge-hold slide timer, the wheel, the hover tracker, and
  the `ModeSurface { kind: "overview" }` whose zoom anchors to
  `cardItem(control.landingId)`.
- `OverviewControl.key()` already maps all four arrows and hjkl; a view
  chooses which directions pick windows (`pickDirs`) and which step
  workspaces (`stepper`). The skyline uses `stepper` on left/right and
  `pickDirs: []`, so ↑/↓ do nothing *(Claude's call: ↑/↓ could also pick
  windows; left free so they can be given a meaning later without
  retraining)*. Shift/Alt + ←/→ already reach `movePicked`/`insertPicked`
  with left/right.
- The hook follows `powerView`: `ModeDef` gets `overviewView`, the shared
  code loads `Mode.resolved("overviewView") ?? <the strip>`.
- `WorkspaceCard` / `WindowTile` already draw a workspace's windows as live
  pictures with pick ring, drop target and tile drag signals; the skyline's
  screen reuses `WorkspaceCard` (sized to its screen rectangle) rather than
  redrawing windows.
- The workspace swing (`Swing.qml`) plays for switches Vesta didn't start,
  including the overview's. After the skyline's own swing, that would be a
  second swing. The skyline's switch must not also trigger the desktop
  swing (see Left to the builder for how).
- Reduce motion: no swing, no slide animation; the view still opens and
  closes (a plain fade or the existing zoom). Motion speed divides
  durations.
- Live-test safety rules in project memory; restart `qs` after installing
  before live checks (hot reload can keep stale code).

## Design

**The split.** `FocusView.qml` stays the window and everything shared.
The part that places and draws workspaces becomes a layout component with
a small contract (names are the builder's):

- In: the workspace ids (`control.ids`), the selected index, the picked
  address, active id, drop/insert state from the drag, the wallpaper,
  monitor size, `pictures.urls`, whether to animate.
- Out: `cardItem(id)`, `tileItem(address)`, `cardAt(pos)`, `gapAt(pos)`,
  a `layoutKey` that changes when content slides under a still pointer,
  which edges trigger the drag-hold slide (top/bottom for the strip,
  left/right for the skyline), the stepper/pickDirs to use, and the
  click / tile-click / tile-drag signals forwarded to `control` and `drag`.
- `Strip.qml` (in `components/overview`) is today's strip moved out
  unchanged in behaviour. `Skyline.qml` (in `modes/spiderman`) is the new one.

**The skyline.**

- Backdrop: the dusk sky and a far skyline silhouette, drawn in code or
  pre-rendered (halftone over a gradient), not the wallpaper.
- One building per workspace, left to right in number order, plus the
  half-built one. Building height, width, and screen height/offset come
  from a deterministic function of the workspace number (in a small
  `lib/skyline.js`, unit-tested), within limits so every screen stays on
  screen and big enough to pick a window.
- The screen is a `WorkspaceCard` at the monitor's aspect ratio with a
  glow; selected gets the accent ring. Size: about a fifth of the screen
  wide *(Claude's first guess, to tune live)*; the selected one may be a
  little larger.
- Webs between neighbouring rooftops; the ticker under the selected
  screen; Spidey perched on the selected roof (a standing frame from the
  sprite set; without the sprite folder, no figure).
- The gap between two buildings is the drop-to-insert gap, with the same
  accent bar standing upright.
- **Opening**: the desktop zooms out into the current workspace's screen
  (the existing `overview` choreography anchored on the landing card works
  for this as-is).
- **Changing selection**: Spidey swings from roof to roof along the webs
  (a short arc, retargetable mid-swing like today's slides) *(Claude's
  call: the perch follows the selection, so Enter needs no swing on exit)*; with many workspaces the skyline slides sideways.
- **Picking**: the switch is asked for exactly as today (on close + 60 ms).
  The exit plays over it. The surface ignores input during the exit, as
  today. *(Claude's calls, user agreed after review:)*
  - Enter, or clicking the building already selected: Spidey is already
    there, so no swing; just today's zoom into the screen.
  - Clicking another building: one arc straight to it (not hop by hop),
    then the zoom. Keep the whole exit short (well under a second); the
    `Linger` duration follows it.
  - Esc: just the zoom out, no swing back.
- **Hyprland's own workspace slide** (Spider-Man mode's `workspaceSwitch`)
  still runs behind the exit, as it does behind today's focus view. Not
  changed: that would mean touching the user's Hyprland animation config.
  The user will decide later whether to remove it; out of scope here.
- **Inserting a workspace** renumbers the ones after it; their buildings
  snap to their new numbers' shapes, no animation.
- **Alt+← / Alt+→**: `OverviewControl.insertPicked` handles only up/down
  today; it needs left/right wired (before/after).

## Left to the builder

- Exact names and shape of the layout contract, and whether the edge-hold
  timer and wheel move into the layout or take a direction from it.
- How the skyline tells the desktop swing to skip this switch (for
  example, `Swing.qml` skips a switch the overview reports it already
  animated).
- Building/screen proportions, colours, glow, web curve, ticker font size,
  swing arc and timings.
- How the far skyline and sky are drawn.
- Whether Spidey's roof-to-roof swing reuses `moves/WebSwing` or a lighter
  arc of the same frames.
- Docs: `docs/components/overview.md` gains the layout seam;
  `docs/modes/spiderman.md` gains the skyline and its keys.
