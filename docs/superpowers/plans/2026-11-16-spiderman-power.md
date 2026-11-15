# Spider-Man Broken-Screen Power Menu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode the power menu is the real screen broken into six shards, one per action, after Spider-Man swings out of the monitor through it.

**Architecture:** `ModeDef` gets a `powerView` component that replaces `Ring`. `PowerScreen` keeps every bit of logic it has (keys, selection, hold timer, running the action, closing) and loads the view. Spider-Man's view, `Shatter.qml`, draws a still of the monitor cut into shards; all geometry is pure JavaScript in `services/lib/shatter.js` so it can be unit tested.

**Tech Stack:** Quickshell (QML, Qt 6.12), `Quickshell.Wayland.ScreencopyView`, `QtQuick.Shapes` (`ShapePath.fillItem`, `Shape.CurveRenderer`), `QtQuick.Effects.MultiEffect`, qmltestrunner.

**Spec:** `docs/superpowers/specs/2026-11-16-spiderman-power-design.md`. Read it first; this plan argues from it.

**Look reference:** `spikes/shatter/shell.qml`, run as `POSE=photo SLOW=3 qs -p spikes/shatter/shell.qml`. The user approved how that looks and moves. It is throwaway: read it for numbers and structure, do not import it.

## Global Constraints

- Realistic glass, not comic ink: thin light cracks, soft sheen, see-through fragments, no "KRAK!", no thick outlines.
- No fine crack may be drawn over the black gaps between shards.
- The action runs at the instant the hold completes, exactly as today. No animation delays it.
- Shard order clockwise from the top: Lock, Suspend, Hibernate, Shut down, Reboot, Log out (the order of `P.ACTIONS`, and of `P.position`).
- The selected shard keeps its picture and gets a yellow edge; it does not turn red.
- The hit and the hole are at the exact centre of the screen.
- The figure is `modes/spiderman/art/leap.png` (742 x 1067, already committed). No sprite, no tilt on the figure.
- One mouse pointer on screen: the still must not contain the pointer.
- Other modes are untouched: with no `powerView`, the menu is today's ring, pixel for pixel.
- Tests: `./scripts/test.sh` (704 passing before this work). Install with `./install.sh --no-deps`, never `--components`. Restart: `qs -c vesta kill`, wait for the process to go, `qs -c vesta -d`.
- Live checks set `VESTA_POWER_COMMAND=true VESTA_LOCK_COMMAND=true VESTA_SLEEP_COMMAND=true` in the shell's environment so no action touches the real session.
- Commits end with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`; review the staged diff before each.

## Review Focus

1. **Portrait or small monitor** (1080 x 1920, 800 x 600): six shards still cover the screen, labels stay inside their shards. Pinned by Task 1's size loop.
2. **The still never arrives:** the menu must still open, as plain dark glass, within 400 ms. Pinned by Task 3 step 6.
3. **A letter held from the first instant:** the hold counts through the entrance and the action runs on time even if no shard has been drawn yet. Pinned by Task 4 step 6.
4. **Reopening while the close is still playing** (toggle twice inside `lingerMs`): the second opening starts clean, with nothing selected, no dropped shard and a new still. Pinned by Task 4 step 6.
5. **Mouse press that isn't on a shard, or that slides off:** a press on the hole closes; sliding to another shard mid-hold cancels the hold. Pinned by Task 3 step 6.

---

### Task 1: Shard geometry

**Files:**
- Create: `services/lib/shatter.js`
- Test: `tests/tst_shatter.qml`

**Interfaces:**
- Consumes: nothing.
- Produces (all points are `{x, y}` in screen pixels; angles in radians, 0 = right, clockwise with y down):
  - `layout(w, h, seed) -> L`: `{ w, h, cx, cy, holeR, edges, seed }`. `cx = w/2`, `cy = h/2`, `holeR = 0.079 * Math.min(w, h)`. `edges` has 7 angles: the nominal `[-120, -60, 0, 60, 120, 180]` degrees, each moved by up to ±6° from `seed`, then `edges[6] = edges[0] + 2π`.
  - `rimRadius(L, angle) -> number`: the jagged hole's radius in that direction, within `holeR * [0.6, 1.5]`.
  - `crack(L, i) -> [point]`: the jagged crack that starts shard `i` (accepts `i` = 6 as 0), from the rim to the screen edge.
  - `shard(L, i) -> [point]`: the closed outline of shard `i`: `crack(i)`, along the screen edge, back down `crack(i+1)`, back along the rim.
  - `inside(poly, x, y) -> bool`.
  - `shardAt(L, x, y) -> int`: 0-5, or -1 inside the hole.
  - `labelAt(L, i) -> point`: where the action's name is centred.
  - `fineCracks(L, i) -> [[point]]`: side branches, rays and broken rings that belong to shard `i`, every point inside `shard(L, i)`.
  - `holdCracks(L, i, from, progress) -> [[point]]`: `from` is a point (mouse) or `null` (key: start on the rim). Cracks grow with `progress` 0-1 and are cut off at the shard's outline.

- [ ] **Step 1: Write the failing tests** in `tests/tst_shatter.qml` (`import "../services/lib/shatter.js" as S`, `import "../services/lib/power.js" as P`):

```qml
readonly property var sizes: [[1920, 1080], [1080, 1920], [800, 600]]

function test_layout() {
    const L = S.layout(1920, 1080, 1);
    compare(L.cx, 960); compare(L.cy, 540); fuzzyCompare(L.holeR, 85.32, 0.01);
    compare(L.edges.length, 7);
    const nominal = [-120, -60, 0, 60, 120, 180, 240];
    for (let i = 0; i < 7; i++)
        verify(Math.abs(L.edges[i] * 180 / Math.PI - nominal[i]) <= 6.001);
    fuzzyCompare(L.edges[6] - L.edges[0], 2 * Math.PI, 1e-9);
}
function test_orderMatchesRing() {          // shard i is where ring option i was
    for (const [w, h] of sizes) {
        const L = S.layout(w, h, 3), r = Math.min(w, h) * 0.3;
        for (let i = 0; i < 6; i++)
            compare(S.shardAt(L, L.cx + r * P.position(i).x, L.cy + r * P.position(i).y), i);
    }
}
function test_everyPointHasOneOwner() {
    for (const [w, h] of sizes) {
        const L = S.layout(w, h, 5), polys = [0, 1, 2, 3, 4, 5].map(i => S.shard(L, i));
        compare(S.shardAt(L, L.cx, L.cy), -1);
        for (let x = 7; x < w; x += 37) for (let y = 7; y < h; y += 37) {
            const k = S.shardAt(L, x, y);
            verify(k >= -1 && k <= 5);
            if (k >= 0) verify(S.inside(polys[k], x, y), `${w}x${h} ${x},${y}`);
            else verify(Math.hypot(x - L.cx, y - L.cy) <= L.holeR * 1.5);
        }
    }
}
function test_labelInsideItsShard() {
    for (const [w, h] of sizes) {
        const L = S.layout(w, h, 2);
        for (let i = 0; i < 6; i++) {
            const p = S.labelAt(L, i);
            compare(S.shardAt(L, p.x, p.y), i);
            verify(p.x > 60 && p.x < w - 60 && p.y > 30 && p.y < h - 30);
        }
    }
}
function test_fineCracksStayOnTheirShard() {
    const L = S.layout(1920, 1080, 4);
    for (let i = 0; i < 6; i++) {
        const lines = S.fineCracks(L, i);
        verify(lines.length >= 8);
        for (const line of lines) for (const p of line) compare(S.shardAt(L, p.x, p.y), i);
    }
}
function test_holdCracks() {
    const L = S.layout(1920, 1080, 4), from = S.labelAt(L, 1);
    const len = lines => lines.reduce((s, l) => s + l.slice(1).reduce((t, p, k) => t + Math.hypot(p.x - l[k].x, p.y - l[k].y), 0), 0);
    compare(len(S.holdCracks(L, 1, from, 0)), 0);
    verify(len(S.holdCracks(L, 1, from, 0.5)) > 0);
    verify(len(S.holdCracks(L, 1, from, 1)) > len(S.holdCracks(L, 1, from, 0.5)));
    for (const line of S.holdCracks(L, 1, from, 1)) {
        compare(line[0].x, from.x); compare(line[0].y, from.y);       // mouse: from the pointer
        for (const p of line) compare(S.shardAt(L, p.x, p.y), 1);
    }
    for (const line of S.holdCracks(L, 2, null, 1)) {                  // key: from the rim
        const d = Math.hypot(line[0].x - L.cx, line[0].y - L.cy);
        verify(d <= L.holeR * 1.6);
        for (const p of line) compare(S.shardAt(L, p.x, p.y), 2);
    }
}
function test_seed() {
    compare(S.crack(S.layout(1920, 1080, 1), 0), S.crack(S.layout(1920, 1080, 1), 0));
    verify(JSON.stringify(S.crack(S.layout(1920, 1080, 1), 0)) !== JSON.stringify(S.crack(S.layout(1920, 1080, 2), 0)));
}
```

- [ ] **Step 2: Run** `./scripts/test.sh 2>&1 | grep -E 'Shatter|Totals'`. Expected: the Shatter tests fail (file missing).

- [ ] **Step 3: Implement `services/lib/shatter.js`.** Follow the file style of `services/lib/power.js`. Take the shapes from the spike's `rimR`, `crack`, `shard` and `fine` functions, with these differences: points are `{x, y}` objects; randomness comes from `L.seed`; cracks and rays that would leave the shard are cut at the outline (step along the segment and stop at the last point `shardAt` still gives `i`), with points pulled 2 px inside so the tests' `shardAt` agrees. `shardAt` decides by the hole first (`distance < rimRadius`), then by which side of the two jagged cracks the point is on (use `inside(shard(L, i), x, y)`, falling back to the angle between `edges` for points exactly on a crack). `labelAt` is 56% of the way from the centre to the screen edge along the shard's middle angle, clamped 60 px from the left/right and 30 px from the top/bottom.

- [ ] **Step 4: Run** `./scripts/test.sh 2>&1 | grep -E 'Shatter|Totals'`. Expected: all Shatter tests pass, total passes 704 + 7.

- [ ] **Step 5: Commit** `feat(power): shard geometry for the broken-screen menu`.

---

### Task 2: A mode can supply the power view

**Files:**
- Modify: `core/ModeDef.qml` (new key), `components/power/PowerScreen.qml`, `components/power/Ring.qml`
- Test: `tests/tst_modes.qml`
- Docs: `docs/components/power.md`, `docs/core.md`

**Interfaces:**
- Produces, on `ModeDef`: `property var powerView: undefined` (a `Component`; unset means the ring).
- Produces, the view contract (what `Ring` has today plus three):
  - in: `selected: int`, `holding: bool`, `progress: real`, `shown: bool` (the menu is open), `ran: int` (index that just ran, else -1), `holdBy: var` (`""`, `"mouse"`, or a key code: PowerScreen's `holder`)
  - out: `signal hovered(int index)`, `signal pressed(int index)`, `signal released`
  - `readonly property bool fullScreen`: true means the view fills the window and nothing is drawn behind it.

- [ ] **Step 1: Write the failing test** in `tests/tst_modes.qml`, next to the existing `resolve` tests, using that file's own fixture style: a mode with no `powerView` resolves `"powerView"` to `undefined`; a mode that sets one resolves to it; a mode that leaves it unset does not inherit another non-Normal mode's.

- [ ] **Step 2: Run** `./scripts/test.sh 2>&1 | grep -E 'Modes|Totals'`. Expected: the new test fails only if `resolve` mishandles the key; if it already passes, keep it as the regression test and go on.

- [ ] **Step 3: Add `powerView` to `core/ModeDef.qml`** with a comment in the style of `workspaceSwitch`'s, stating the view contract above in three lines.

- [ ] **Step 4: Change `PowerScreen.qml`.**
  - `property real progress: 0` and `property int ran: -1` on the root. `fill` animates `root.progress`; `cancelHold()` zeroes it. `run(index)` sets `ran = index` before `PowerPanel.close()`. Opening resets `ran = -1`.
  - Replace the `Ring { id: ring ... }` with a `Loader { id: view; sourceComponent: Mode.resolved("powerView") ?? ringComponent }` and a `Component { id: ringComponent; Ring {} }`. Bind the six "in" properties into `view.item` and connect the three signals to the handlers `Ring` used (same bodies as today).
  - Size: `view.item.fullScreen ? fill the scrim : centred` as the ring is today.
  - When `fullScreen`: the scrim `ModeFrame` gets `frame: null` (draws nothing) and `color: "transparent"`. Its `MouseArea` stays, so a press the view does not accept still closes the menu.
  - Nothing else changes: keys, focus grab, `Linger`, `ModeSurface { kind: "power" }`.

- [ ] **Step 5: `Ring.qml`** gains `property bool shown`, `property int ran: -1`, `property var holdBy: ""` (unused) and `readonly property bool fullScreen: false`.

- [ ] **Step 6: Verify nothing changed in Normal.** `./scripts/test.sh` all pass. Install, restart, set mode Normal, `qs -c vesta ipc call power open`, take a `grim` screenshot (monitor eDP-1 is at `0,1080 1920x1080`) and compare by eye with one taken from `main` before this task; check hover, a letter hold released early, a letter hold to the end (with the three `VESTA_*_COMMAND` variables set), Esc, and a click on the dim.

- [ ] **Step 7: Docs.** `docs/components/power.md` "Modes" section: a mode can replace the whole view with `powerView`. `docs/core.md`: `powerView` beside `workspaceSwitch`.

- [ ] **Step 8: Commit** `feat(power): a mode can supply the power view`.

---

### Task 3: The broken screen, standing still

The menu after the break has settled: the still cut into shards, the hole, cracks, names, selection and mouse. No motion yet.

**Files:**
- Create: `modes/spiderman/Shatter.qml`
- Modify: `modes/spiderman/qmldir` (add `Shatter 1.0 Shatter.qml`), `modes/spiderman/ModePack.qml`
- Test: `tests/qmldir_test.sh` covers the qmldir line; the rest is checked live.

**Interfaces:**
- Consumes: Task 1's `shatter.js`; Task 2's view contract; `P.ACTIONS` from `services/lib/power.js`.
- Produces: `Shatter` (implements the view contract, `fullScreen: true`), with `property bool settled` (true when the shards are at rest and the mouse may select). In this task `settled` is true as soon as the still is ready. `property var layout` is `S.layout(width, height, seed)`, with a new `seed` each time `shown` turns true.

- [ ] **Step 1: `ModePack.qml`**: `readonly property Component shatter: Component { Shatter {} }`, `powerView: shatter`, and add `power` to `choreographies` with a choreography that shows and hides the surface at once with no fade or slide (the view animates itself; read `core/SpriteChoreography.qml` and the `pinned` choreography in this file for the shape). `lingerMs` stays 1200, which is what keeps the window mapped for the closing animation.

- [ ] **Step 2: The still.** A `ScreencopyView` (`captureSource` = the window's screen, `live: false`, `paintCursor: false`, not visible) and a `ShaderEffectSource` of it used as `fillItem`. A new capture each time `shown` turns true, taken before the view draws anything. The view draws nothing until `hasContent`; a 400 ms timer sets `property bool plain: true` if it has not arrived, and the shards are then filled with `#16264d` instead.

- [ ] **Step 3: The pointer.** The spike's still showed a second pointer although `paintCursor: false` was set. Find out why (try: the property set before `captureSource`; `hyprctl keyword cursor:invisible true` round the capture is NOT acceptable as it changes the user's config state; check Quickshell's source for when `paintCursor` is applied). Acceptance in step 6. If it cannot be fixed inside Quickshell's API, stop and report instead of working around it.

- [ ] **Step 4: Draw, back to front:** a `#050508` rectangle; six shards (one `Shape` each, `Shape.CurveRenderer`): a `ShapePath` filled with the still and a 3 px `rgba(0,0,0,0.55)` stroke, a second `ShapePath` with the sheen gradient and a 1 px `rgba(1,1,1,0.75)` stroke, a 20% black wash so names read on a white screen, then the shard's `fineCracks` as a 2.2 px `rgba(0,0,0,0.35)` line under a 0.9 px `rgba(1,1,1,0.8)` line; the shard's label at `labelAt`: the action's name (the mode's heading font, 34 px, white, dark outline) and its letter under it (17 px). Shards rest pushed 20 px outward along their middle angle. Gradient stops, colours and widths are the realistic branch of the spike.

- [ ] **Step 5: Selection, hint and mouse.**
  - The selected shard moves 15 px further out and its edge stroke becomes the mode's yellow (the colour `ComicButton` uses when chosen), 4 px. Its name turns the same yellow.
  - A caption at the bottom centre in the mode's `Caption` style: "Hold a letter" with nothing selected, "Hold U or Enter" (the selected action's letter) when selected, "Keep holding" while holding.
  - One `MouseArea` over everything, `hoverEnabled`. While `settled`: position changes emit `hovered(S.shardAt(...))` when the index changes and is not -1; a press on a shard emits `pressed(index)` and remembers the press point as `holdFrom`; release or cancel emits `released`; moving onto another shard while pressed emits `released`. A press where `shardAt` is -1 (the hole), or any press while not `settled`, sets `mouse.accepted = false` so PowerScreen's own area closes the menu.

- [ ] **Step 6: Verify live** (install, restart, Spider-Man mode, `VESTA_*_COMMAND` set). With `grim` screenshots:
  - over a dark terminal and over a white page: six shards showing the real screen, a hole in the middle, all six names readable, no crack over a gap;
  - exactly one mouse pointer in the screenshot;
  - arrow keys go round in the same order as the ring did; the selected shard has the yellow edge;
  - hover selects; a press on the hole closes; pressing a shard and sliding to its neighbour cancels (the caption returns to "Hold … or Enter");
  - force the fallback (temporarily set `captureSource: null`): plain dark shards appear within 400 ms and everything else works; put it back;
  - Normal mode still shows the ring.
  `./scripts/test.sh`: all pass.

- [ ] **Step 7: Commit** `feat(spiderman): the power menu is the broken screen (still)`.

---

### Task 4: The entrance, the hold and the exits

**Files:**
- Modify: `modes/spiderman/Shatter.qml`
- Create if the file passes ~350 lines: `modes/spiderman/ShatterFigure.qml` (the figure, its shadow and web), registered in `qmldir`.

**Interfaces:**
- Consumes: Task 3's `Shatter`, `settled`, `layout`, `holdFrom`; the view contract's `shown`, `ran`, `progress`, `holding`, `holdBy`; `Settings.motionSpeed`.

All times below are at motion speed 1 and are divided by `Settings.motionSpeed` (clamped 0.5-2 as `Linger` does). They are the spike's values; tune by eye against the spike.

- [ ] **Step 1: Entrance** (starts when the still is ready or `plain` is set; `t` in ms):
  - 0-700: the unbroken still is shown whole. The figure (`art/leap.png`) is drawn in the centre as a shadow: tinted black, blurred (`MultiEffect`, `colorization: 1`, `blur: 0.45`), 60% opaque, growing with `0.012 + 0.26 * u³` of its natural size (`u = t/700`), rising 70 px to the centre. A web line runs from his hands (15% right of the picture's centre, at its top edge) straight up off the top of the screen, and is part of the shadow.
  - 700: the break. White flash, 0.8 opacity fading in 110 ms. The whole view shakes: 16 px horizontally and 11 px vertically, decaying with `exp(-ms/130)`. The shards appear, thrown 95 px out, settling to their 20 px rest with `exp(-ms/190)`, each tilted toward the viewer about the axis across its own direction by up to 9° (times `0.6 + 0.8 * random` per shard), settling to ±1.6° alternating.
  - 700-1040: the figure in full colour, no blur, staying in the centre, growing from 0.27 to about 1.6 of natural size (`+1.3 * v²`), rising 60 px, fading over the last quarter. The web stays in his hands.
  - 700-1700: 26 glass fragments fly out from the rim and grow, as in the spike (see-through `rgba(0.8,0.9,1,0.38)` with a thin white edge).
  - 1000-1250: the names and the caption fade in. `settled` becomes true at 1250.
- [ ] **Step 2: Hold cracks.** While `progress > 0` on the selected shard, draw `S.holdCracks(layout, selected, holdBy === "mouse" ? holdFrom : null, progress)` in the fine-crack style, plus a small bright dot at `holdFrom` for a mouse hold. They are drawn as soon as the shards exist, whatever `settled` says, so a letter held from the first instant shows its cracks the moment the glass breaks. When `progress` drops to 0 they are gone.
- [ ] **Step 3: An action ran** (`ran >= 0`): that shard falls: down 760 px with `f²`, turning 28°, fading in its last 40%, over 450 ms, leaving black. The other shards stay. This plays inside the 1200 ms linger; the action has already run.
- [ ] **Step 4: Closed without choosing** (`shown` false, `ran < 0`): the shards slide back to no gap and no tilt in 200 ms, then cracks, hole and labels fade out in 220 ms over the whole still, leaving the unbroken picture until the window unmaps. If the close arrives during the entrance, go straight to the whole still.
- [ ] **Step 5: Reopening.** Every time `shown` turns true: new `seed`, new capture, entrance from `t = 0`, `settled` false, no fallen shard, whatever state the last close left.
- [ ] **Step 6: Verify live** (same setup as Task 3 step 6; use `Settings.motionSpeed` 0.5 to watch slowly):
  - the entrance matches the spike: shadow, break at the centre, flash, shake, tilt, fragments, he comes out feet first and stays centred; the settled picture is not zoomed in;
  - open and hold `U` from the first instant: with `powerHold` 1 the action runs about 1 s after the key went down (check the time with `VESTA_SLEEP_COMMAND='date +%s.%N > /tmp/vesta-held'` against the time the key was sent), and the cracks are visible from the break onward;
  - the mouse does nothing until the names are in;
  - mouse hold: cracks start at the pointer and stay on that shard; release early: they vanish;
  - each of the six actions held to the end: its shard falls;
  - Esc at every stage (during the shadow, during the break, settled, while holding) closes cleanly;
  - `qs -c vesta ipc call power toggle` twice within half a second, then open again: a clean entrance, nothing selected;
  - frame rate: add a temporary `FrameAnimation` counter as the spike does, confirm it holds the display rate through the break, remove it.
  `./scripts/test.sh`: all pass.

- [ ] **Step 7: Commit** `feat(spiderman): Spidey breaks the screen to open the power menu`.

---

### Task 5: Docs and the old spec line

**Files:**
- Modify: `docs/modes/spiderman.md` (a "Power menu" section: what plays, how to choose, that the still freezes a playing video, the figure's file), `docs/components/power.md` (the "Modes" section names Spider-Man's view), `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md` line 151 ("Builder's call, within the look." becomes a pointer to the new spec).

- [ ] **Step 1:** Write the three changes. Plain words, the same voice as the surrounding text.
- [ ] **Step 2:** `./scripts/test.sh` all pass; `./install.sh --no-deps`; restart; one last open/close in Spider-Man and in Normal.
- [ ] **Step 3: Commit** `docs(spiderman): the broken-screen power menu`.
