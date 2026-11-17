# Spider-Man Skyline Overview Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode the overview's focus view (SUPER+TAB) is a dusk city skyline: one building per workspace, its live picture on a Times Square-style screen, Spidey perched on the selected roof; every other mode keeps today's vertical strip.

**Architecture:** `FocusView.qml` keeps the window and everything shared (OverviewControl, the workspace list, the hand-synced `cards` model, WindowStills, WindowDrag, the wheel, the hover tracker, the zoom surface). The strip's placement and drawing move out into `components/overview/Strip.qml`, loaded through a new `ModeDef.overviewView` hook (`Mode.resolved("overviewView") ?? strip`, as `powerView` is). Spider-Man supplies `modes/spiderman/Skyline.qml`; its geometry is pure JS in `modes/spiderman/lib/skyline.js`, unit-tested.

**Tech Stack:** Quickshell (QML, Qt 6), qmltestrunner via `./scripts/test.sh`, `QtQuick.Shapes` for webs, the core sprite parts (`SpriteSource`, `SpriteFigure`).

**Spec:** `docs/superpowers/specs/2026-11-17-spiderman-skyline-design.md`. Read it first; this plan argues from it. Mockup: `.superpowers/brainstorm/642059-1794869309/content/skyline-v2.html` (look reference only).

## Global Constraints

- Normal (and any mode without `overviewView`) looks and behaves exactly as today, pixel for pixel and key for key.
- No `if (mode === "spider-man")` in `components/overview`; the mode supplies only drawing.
- The switch is asked for exactly when it is today (`OverviewControl.closeThen`, close + 60 ms). No animation delays it.
- Pointing never selects another building: `hoverSelects` stays `false`.
- Skyline keys: ←/→, h/l, the wheel select the workspace; Tab/Shift+Tab pick a window; Shift+←/→ move it; Alt+←/→ insert before/after; ↑/↓ do nothing.
- Building shape and screen position are a pure function of the workspace number.
- Hyprland's own workspace slide is not touched (user will decide later).
- Reduce motion: no swing, no slide animation. Motion speed divides durations (`Math.max(0.5, Math.min(2, Settings.motionSpeed))`).
- Without the sprite folder: no figure, everything else works.
- Tests: `./scripts/test.sh` (735 passing before this work). Install with `./install.sh --no-deps`, never `--components`. Restart: `qs -c vesta kill`, wait until the process is gone, `qs -c vesta -d` (hot reload can keep stale code).
- Live-test safety (project memory): never two `qs -c vesta`; check the lock screen and window focus before injected keys; detach targets before kill keys.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; review the staged diff before each.

## Review Focus

1. **Many workspaces (10+):** the selected building is always fully on screen, the skyline slides to it, and clicks/drops land on the building drawn under the pointer while it slides. Pinned by Task 1 `test_scrollKeepsSelected` and Task 4 step 5.
2. **One workspace only** (just the current one plus the empty one): two buildings, centred, nothing overlaps the edges. Pinned by Task 1 `test_fewCentred`.
3. **Mode switched while the overview is open, or overview reopened mid-exit:** the Loader swaps cleanly; reopening mid-exit carries on, no stale Spidey arc. Pinned by Task 2 step 6 and Task 4 step 5.
4. **Normal's strip after the split:** drag-hold at top/bottom, gap insert bar, wheel, Alt+↑/↓ all still work. Pinned by Task 2 step 6.
5. **The desktop swing playing twice:** a skyline switch must not also trigger Spidey's workspace-follow swing, but SUPER+wheel right after closing still must. Pinned by Task 4 step 5.

---

### Task 1: Skyline geometry

**Files:**
- Create: `modes/spiderman/lib/skyline.js`
- Test: `tests/tst_skyline.qml`

**Interfaces:**
- Produces (all pure, `.pragma library`):
  - `building(id: int, sw: real, sh: real) -> { w, h, screenY }`: building width and height and the screen's top measured from the building's top, in px, for a screen of `sw × sh`. Deterministic per `id`.
  - `layout(ids: int[], extraId: int, W: real, H: real, selected: int) -> { sw, sh, pitch, offset, items: [{ id, x, y, w, h, sx, sy, half }] }`: `x, y, w, h` the building rect in window coords (bottom on the ground line), `sx, sy` the screen's top-left, `half` true for `extraId` (the half-built one). `offset` is the horizontal slide applied (already included in every `x`/`sx`).
  - `hit(L, x: real, y: real) -> int`: id of the building whose rect contains the point (screen counts), 0 for none.
  - `gapAt(L, x: real, y: real) -> int`: for a point between buildings i and i+1 (horizontally between them, vertically above ground), `ids[i] + 1`; else 0. Only gaps between two buildings count.
- Values (Claude's first guesses, from the spec; tune live): `sw = W * 0.2`, `sh = sw * H / W`; `pitch = sw * 1.4`; ground line at `H * 0.92`; building `w` in `[sw * 1.12, sw * 1.3]`, `h` in `[H * 0.45, H * 0.8]`, `screenY` in `[sh * 0.1, h - sh - H * 0.06]`; the half-built building `h = H * 0.3`. Shape from a hash of `id` (e.g. `Math.imul(id, 2654435761) >>> 0`) — not `Math.random`.
- Slide: if `ids.length * pitch <= W` the row is centred, `offset` fixed; else the selected building is centred, clamped so the row never leaves a gap at either end.

- [ ] **Step 1: Write the failing tests** in `tests/tst_skyline.qml` (style of `tst_shatter.qml`, import `"../modes/spiderman/lib/skyline.js" as K`), over sizes `[[1920,1080],[1080,1920],[1280,800]]`:
  - `test_deterministic`: `building(4, ...)` deep-equals itself on two calls; ids 1..20 are not all the same height.
  - `test_screenInsideBuilding`: for ids 1..30, `screenY >= 0` and `screenY + sh <= h`, and the screen's left/right are inside the building.
  - `test_fewCentred`: `layout([1,2],2,W,H,0)` — two items, mean of building centres equals `W/2` (±1), every `x >= 0`, every `x + w <= W`.
  - `test_noOverlap`: for 5 ids, `items[i].x + items[i].w <= items[i+1].x`.
  - `test_scrollKeepsSelected`: 14 ids, for each `selected`, the selected item's `x >= 0` and `x + w <= W`; first item's `x <= pitch` when `selected = 0`, last item's right `>= W - pitch` when last selected.
  - `test_hit`: centre of item 2's screen → its id; centre of item 2's roof area below the screen → its id; a point in the sky above all buildings → 0.
  - `test_gap`: midpoint between items 1 and 2 at ground − 10 → `ids[1] + 1`; left of the first building → 0.
  - `test_halfBuilt`: the `extraId` item has `half: true` and is shorter than every other building.

- [ ] **Step 2: Run** `./scripts/test.sh 2>&1 | grep -E 'Skyline|Totals'`. Expected: Skyline tests FAIL (module missing).

- [ ] **Step 3: Implement** the four functions in `modes/spiderman/lib/skyline.js`, with a header comment saying why shapes are keyed by number (spec: the same building every time) and that inserting renumbers and so snaps shapes.

- [ ] **Step 4: Run** `./scripts/test.sh 2>&1 | grep -E 'Skyline|Totals'`. Expected: all pass, total 735 + new.

- [ ] **Step 5: Commit** `feat(spiderman): skyline geometry`.

---

### Task 2: A mode can supply the overview's focus layout

**Files:**
- Modify: `core/ModeDef.qml` (new key), `components/overview/FocusView.qml`, `components/overview/OverviewControl.qml` (`insertPicked`)
- Create: `components/overview/Strip.qml`
- Modify: `components/overview/qmldir` if the folder lists types
- Test: `tests/tst_modes.qml`
- Docs: `docs/components/overview.md`, `docs/core.md`

**Interfaces:**
- Produces, on `ModeDef`: `property var overviewView: undefined` (a `Component`; unset means the strip).
- Produces, the layout contract (both `Strip` and `Skyline` implement it):
  - in (set by FocusView): `control: OverviewControl`, `drag: WindowDrag`, `pictures: WindowStills`, `cards: ListModel` (rows `{ wid }`), `wallpaper: string`, `slide: bool` (animate slides), `showing: bool`
  - out: `readonly property string axis` (`"vertical"` | `"horizontal"`), `readonly property real layoutKey` (changes whenever content moves under a still pointer), `function cardItem(id: int): Item`, `function tileItem(address: string): Item`, `function cardAt(pos: point): int`, `function gapAt(pos: point): int` (positions in window coordinates).
  - The layout owns the card `Repeater` and wires each `WorkspaceCard`'s signals to `control`/`drag`/`pictures` exactly as FocusView does today.
- FocusView derives from `axis`: vertical → `pickDirs: ["left","right"]`, stepper on up/down (today's); horizontal → `pickDirs: []`, stepper on left/right with `O.stripStep`. The edge-hold timer watches top/bottom (vertical) or left/right (horizontal) and steps `"up"/"down"` or `"left"/"right"`. The wheel steps `"up"/"down"` or `"left"/"right"` by axis.
- `OverviewControl.insertPicked(dir)`: `"left"` acts as `"up"` (before), `"right"` as `"down"` (after).

- [ ] **Step 1: Write the failing test** in `tests/tst_modes.qml`, beside the `powerView` tests and in their fixture style: no `overviewView` → `Mode.resolved` gives `undefined`; a mode that sets one resolves to it; unset doesn't inherit another non-Normal mode's.

- [ ] **Step 2: Run** `./scripts/test.sh 2>&1 | grep -E 'Modes|Totals'`. Expected: new test fails if `resolve` mishandles the key; if it passes already, keep it as the regression test.

- [ ] **Step 3: Add `overviewView`** to `core/ModeDef.qml` with a comment like `powerView`'s stating the contract in three lines.

- [ ] **Step 4: Move the strip out.** `Strip.qml` takes today's `Backdrop`, `strip` item (its `y` Behavior), the gap bar and the `cardRepeater` with `cardItem`/`tileItem`/`cardAt`/`gapIndex`/`gapAt` and the sizes (`cardW`, `cardH`, `gap`, `pitch`), unchanged; `axis: "vertical"`, `layoutKey: strip.y`. FocusView replaces them with `Loader { id: layout; anchors.fill: parent; sourceComponent: Mode.resolved("overviewView") ?? stripComponent }` inside the `ModeSurface`, binds the "in" properties into `layout.item`, and routes `anchorItem`, `tileItem`, `hoverAt`, `drag.cardAt/gapAt/layoutKey` through `layout.item` (null-safe). `cards.clear()` on linger end stays in FocusView.

- [ ] **Step 5: `insertPicked`** accepts `"left"`/`"right"` as above.

- [ ] **Step 6: Verify Normal is unchanged.** `./scripts/test.sh` all pass. Install, restart, mode Normal, `qs -c vesta ipc call overview focus`; `grim` screenshots (eDP-1 at `0,1080 1920x1080`) against ones taken on `main` before this task. Check by hand: ↑/↓ and wheel, ←/→ pick, Shift+↓ move, Alt+↓ insert, drag onto a card, drag held at the bottom edge slides, drag into a gap shows the bar, Esc, click a window. Then switch mode to Spider-Man and back while it's open: no warnings in `qs -c vesta log`, still the strip.

- [ ] **Step 7: Docs.** `docs/components/overview.md`: a mode can replace the focus view's layout with `overviewView` (the contract). `docs/core.md`: `overviewView` beside `powerView`.

- [ ] **Step 8: Commit** `refactor(overview): a mode can supply the focus view's layout`.

---

### Task 3: The skyline, standing still

**Files:**
- Create: `modes/spiderman/Skyline.qml` (the layout), `modes/spiderman/SkylineBuilding.qml` (one building: body, lit windows, number, screen, ticker), `modes/spiderman/SkylineSky.qml` (gradient, halftone, far silhouette)
- Modify: `modes/spiderman/ModePack.qml` (`overviewView: skyline`), `modes/spiderman/qmldir` if it lists types

**Interfaces:**
- Consumes: Task 1's `K.layout`, `K.hit`, `K.gapAt`; Task 2's layout contract.
- Produces: `Skyline` with `axis: "horizontal"`, `layoutKey` = the layout's `offset`, `cardAt` → `K.hit`, `gapAt` → `K.gapAt`, `cardItem(id)` → that building's `WorkspaceCard` (the screen; the zoom anchors on it).
- Each screen is a `WorkspaceCard` at `sw × sh` (the selected one may be up to 1.1×) with the same bindings Strip uses (`selected`, `dropTarget`, `live`, `poll: 100`, `hiddenAddress`, `pickedAddress`, `stills`, the click/drag signals), plus a soft glow behind it; selected adds the accent ring (`Theme.accent`, the mode's yellow).
- A click anywhere on a building (not just its screen) is `control.go(id)`.
- The ticker: under the selected screen, the selected workspace's window classes upper-cased, joined with ` · `, title font (`Mode.style("titleFont")`), clipped to the screen width.
- The half-built building: dashed outline, a crane line, a blank screen frame; its `WorkspaceCard` still exists (the drop target / zoom anchor) but draws no wallpaper (`wallpaper: ""`).
- Webs: a sagging quadratic curve (`ShapePath`, ink stroke) from each roof's right corner to the next roof's left corner.
- The gap insert bar stands upright between the two buildings `drag.insertId` / `gapAt` point to.

- [ ] **Step 1: Build** the three files and set `overviewView` in `ModePack.qml` next to `powerView`, with a one-line comment.

- [ ] **Step 2: Run** `./scripts/test.sh`. Expected: all pass (no new unit tests; the geometry is Task 1's).

- [ ] **Step 3: Live check (look).** Install, restart, Spider-Man mode, open the focus view. Screenshot. Compare with the mockup by eye: varied heights, screens at varied heights, webs between roofs, yellow ring and ticker on the selected one, half-built one last, numbers readable. Tune sizes in `skyline.js` if a screen is too small to pick a window from (Task 1 tests must still pass).

- [ ] **Step 4: Live check (input).** ←/→ and wheel select; ↑/↓ do nothing; Tab picks; hovering a window on the selected building picks it, on another building does nothing; click a building → go; click a window → focus it; Shift+→ moves the picked window (selection follows); Alt+→ inserts after; drag a window onto another building; drag into a gap (bar shows, drop inserts); drag held at the right edge with 10+ workspaces slides; Esc returns.

- [ ] **Step 5: Commit** `feat(spiderman): the skyline overview`.

---

### Task 4: Spidey on the roofs, and the exit

**Files:**
- Modify: `modes/spiderman/Skyline.qml`, `core/WorkspaceLead.qml`
- Create: `modes/spiderman/SkylinePerch.qml` (the figure, its arc between roofs)
- Test: `tests/tst_skyline.qml` (arc maths)

**Interfaces:**
- Consumes: `SpriteSource` / `SpriteFigure` as `hang/Hang.qml` uses them; the pack's `"stand"` frame for perching and a swing frame (as `moves/WebSwing` picks one) mid-arc.
- Produces: `K.arc(from: point, to: point, t: real) -> { x, y, angle }` in `skyline.js`: a pendulum-like arc dipping below the line between two roof points (depth ≈ 0.35 × distance, Claude's guess); `t` 0..1; `t = 0` is `from`, `t = 1` is `to`.
- Produces, on `WorkspaceLead`: `function claim(monitor: string)`: records `dispatched[monitor] = Date.now()` so the next workspace event there is treated as ours (no follow swing).

- [ ] **Step 1: Write the failing test** `test_arc`: `arc(a,b,0)` equals `a`, `arc(a,b,1)` equals `b`, `arc(a,b,0.5).y` is below both (greater y) by ≈ `0.35 × |b − a|` (±10 %).

- [ ] **Step 2: Run** `./scripts/test.sh 2>&1 | grep -E 'Skyline|Totals'`. Expected: `test_arc` FAILS.

- [ ] **Step 3: Implement `K.arc`**; run again, expected PASS.

- [ ] **Step 4: Build the motion.**
  - The perch follows the selected building's roof (at the screen-side corner). Selection change: he swings along `K.arc` to the new roof (about 220 ms / speed); a new step mid-swing retargets from where he is.
  - Exit: when FocusView's `showing` goes false and `control.landingId !== selected` (a click on another building), he arcs to the landing roof while the zoom runs into that screen (the zoom already anchors on `cardItem(landingId)`). Enter, or a click on the selected building: no arc. Esc: no arc.
  - Whenever the exit will switch workspace (`control.landingId !== control.activeId`), `Skyline` calls `WorkspaceLead.claim(control.monitorName)` so `Swing.qml` doesn't follow with a second swing. Add `claim` to `WorkspaceLead` with a comment saying who calls it and why.
  - Reduce motion: no arc, the perch jumps; the skyline's slide `Behavior` is off. Without the sprite folder: no figure.
  - The skyline's slide (`offset`) animates on `slide` like the strip's `y` (300 ms / speed, OutCubic).

- [ ] **Step 5: Live check.** Install, restart, Spider-Man mode. ←/→ fast: arcs retarget, no jumps back. Click a far building: one arc while zooming, lands on that workspace, and **no** desktop swing follows. Enter: just the zoom. Esc: just the zoom out. Close and immediately SUPER+wheel: the desktop follow swing still plays. Toggle the overview twice inside 300 ms: reopens clean, Spidey on the current building. Reduce motion on: no arc, no slide, view still opens/closes. Move the sprite folder aside (rename, restore after): skyline works, no figure, no warnings.

- [ ] **Step 6: Commit** `feat(spiderman): Spidey swings between rooftops`.

---

### Task 5: Docs

**Files:**
- Modify: `docs/modes/spiderman.md` (the overview: skyline, keys table from the spec, how it's built: `Skyline`, `SkylineBuilding`, `SkylineSky`, `SkylinePerch`, `lib/skyline.js`; move "the skyline overview" out of the "comes later" line), `docs/components/overview.md` (focus view section: in Spider-Man mode the layout is the skyline, keys turn sideways)

- [ ] **Step 1: Write** the two doc changes.
- [ ] **Step 2: Run** `./scripts/test.sh` (qmldir/docs tests still pass). Expected: all pass.
- [ ] **Step 3: Commit** `docs(spiderman): the skyline overview`.
