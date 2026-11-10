# Spider-Man round 4: tethers, cobwebs, notification yanks — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode, small panels, the OSD, Alt+Tab, Settings, the system monitor and notification bubbles arrive, hang and leave on webs, with the little sprite Spider-Man joining in by chance.

**Architecture:** The round-3 sprite engine is split so any choreography can use it: a pure stepper (`Sp.advance`) and a drawing layer (`SpriteLayer`). A new core base, `SpriteChoreography`, plays a mode's enter/exit move lists for one surface, moves the surface by the pose (`pose.target`) so web and panel share one clock in one window, and holds the last pose while shown. Windows that are smaller than what's drawn become full-screen layers with an input mask, the way `Popups.qml` already works. Spider-Man supplies the moves and four choreographies (Hang, Pinned, Cobwebbed, Bubble).

**Tech Stack:** Quickshell / QML (Qt 6), Hyprland 0.57 layer shell, Python via `uv run` for the sprite build, qmltestrunner (`scripts/test.sh`).

**Spec:** `docs/superpowers/specs/2026-11-10-spiderman-tethers-design.md` (builds on `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md`).

## Global Constraints

- Input never waits for animation: keys and clicks reach a panel the moment it's asked for; a closing window takes no clicks or keys.
- Reduce motion: no choreography plays (ModeSurface already skips it); Motion speed divides every duration (`Settings.motionSpeed`, clamped 0.5–2).
- Components keep no `if (mode === "spiderman")` branches; Normal defines every new kind and token, with today's look and placement.
- Webs always hang from the **top of the screen**, even with the bar at the bottom.
- Copyrighted sprite art never enters git; without built figures everything plays with webs alone.
- Never write `~/.config/hypr`; never two `qs -c vesta` instances (check `pgrep -af 'quickshell|^qs '` after restarts); kill-test safety for any injected input.
- Review the staged diff before every commit. Python only through `uv`.
- Core files read Theme/Settings/Mode with defaults (`?? fallback`): in qmltestrunner those singletons are broken stubs.

## Review Focus

1. A panel closed while it's still arriving (or reopened while leaving): it must turn around from where it is, never jump to its rest place or vanish.
2. The OSD held on a volume key: repeated updates while shown must not restart the strand or bring Spidey.
3. Notification bubbles reflowing (one above leaves) while another holds a strand: the strand stays attached to its bubble's moving top edge.
4. Bar at the bottom: quick settings/history open from the bottom, yet their strand still runs to the top of the screen and nothing sits under the bar.
5. No figures built (fresh install) or the Luka set (no projectile frames): every choreography still runs with webs, splats and cobwebs alone, no errors.

Each has a test in the task that owns it (marked **RF1**–**RF5**).

---

## File structure

| File | Job |
|---|---|
| `core/lib/sprites.js` | + `advance()`: steps a move list (pure) |
| `core/SpriteLayer.qml` (new) | Draws one pose: lines, splats, figure, word |
| `core/SpriteSwitch.qml` | Uses `advance` + `SpriteLayer` (behaviour unchanged) |
| `core/Figures.qml` (new singleton) | The active mode's built figures (was a SpriteSource inside SwitchStage) |
| `core/SpriteChoreography.qml` (new) | Choreography base playing enter/exit move lists for one surface |
| `core/Choreography.qml`, `core/ModeSurface.qml` | + `reason`, `urgent`, `body`; rotation allowed |
| `core/ModeDef.qml`, `core/Linger.qml`, `core/lib/modes.js` | + `figures`, `lingerMs`; new kinds documented |
| `core/lib/place.js` (new) | Layer-shell placement maths for full-screen hosts |
| `components/{quicksettings/Panel,notifications/HistoryPanel,notifications/Popups,settings/SettingsWindow,osd/Osd}.qml` | Full-screen + mask; placement via `place.js` |
| `components/sysmon/SysmonWindow.qml` | `fillScreen` token; `body` |
| `services/Notifs.qml`, `services/lib/notifs.js` | Why a popup left (`leftBy`) |
| `modes/spiderman/lib/tether.js` (new) | Pure motion for webs: bounce, hang angle, flick path, strand top |
| `modes/spiderman/hang/` (new) | Choreographies `Hang`, `Pinned`, `Cobwebbed`, `Bubble`, `Cobweb.qml`, and their moves |
| `modes/spiderman/sprites/{packs.json,build.py}` | New roles `fall`, `fire`, `cling`; pack-level `shot`, `burst` |

---

### Task 1: Split the sprite engine into a stepper and a drawing layer

**Files:**
- Modify: `core/lib/sprites.js`, `core/SpriteSwitch.qml`, `core/SpriteMove.qml` (pose docs), `modes/spiderman/moves/{WebShot,WebSwing,LetGo,Land,RunIn}.qml`
- Create: `core/SpriteLayer.qml`
- Test: `tests/tst_sprites.qml`, `tests/tst_spiderman.qml`, `tests/tst_swingmotion.qml`

**Interfaces:**
- Produces: `Sp.advance(moves: array, state: {i, mt0, end, start}, t: real, ctxAt: function(mt0, start) -> ctx) -> { pose, done: bool, ended: [move] }`. Mutates `state` (i, mt0, end, start) as moves finish; `ended` lists moves whose end passed this step (in order); `done` when the last one ended (pose then null).
- Produces: pose shape (replaces `strip`/`tether`/`splat`): `lines: [{from:{x,y}, to:{x,y}, alpha}]`, `splats: [{name, x, y, angle?, alpha?}]`, plus unchanged `role, by, x, y, angle, alpha, word`. Optional `target` (Task 6).
- Produces: `SpriteLayer { pose: var; packDir: string; packMeta: var; pixel: real; face: int; fallbackStrip: url }`; draws every line with the pack's web tile (fallback tile without a pack), every splat (pack image by name), the figure, the word.

- [ ] **Step 1: Write the failing tests** in `tests/tst_sprites.qml`:
  - `test_advanceWalksMoves`: two stub moves (durations 100, 50); at t=120 → `state.i === 1`, `ended.length === 1`; at t=200 → `done === true`, `pose === null`.
  - `test_advanceStartsFromEndPose`: second move's `c.start` equals first move's pose at its end.
  - `test_advanceSkipsZeroLength`: a move with duration 0 is ended in the same step, its end pose handed on.
  - Update existing swing tests that read `pose.strip`/`pose.tether`/`pose.splat` to read `pose.lines[0]`, `pose.lines[1]`, `pose.splats[0]`.
- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | tail -30` — Expected: FAIL, `advance is not a function` and the renamed fields undefined.
- [ ] **Step 3: Implement** `advance` in `core/lib/sprites.js` (the loop now in `SpriteSwitch.step`), `SpriteLayer.qml` (the drawing now at the bottom of `SpriteSwitch.qml`, generalised to Repeaters over `lines`/`splats`), switch `SpriteSwitch` to both (it keeps its segment/camera/`fires` logic; `fires` is read from `ended`), and rewrite the five moves' poses to the array fields. `WebSwing`'s window pull becomes `lines[1]`.
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | tail -5` — Expected: all pass (629 + new).
- [ ] **Step 5: Commit** `refactor(sprites): stepper and drawing layer any choreography can use`.

### Task 2: Figures for every surface, and the chance setting

**Files:**
- Create: `core/Figures.qml` (singleton; add to `core/qmldir`)
- Modify: `core/ModeDef.qml`, `core/SwitchStage.qml`, `core/SpriteSource.qml` (comment), `core/Settings.qml`, `modes/spiderman/ModePack.qml`, `components/settings/LookPage.qml`, `docs/components/settings.md`
- Test: `tests/tst_spiderman.qml`

**Interfaces:**
- Produces: `ModeDef.figures: string` (folder under `Paths.dataDir`, "" none; moved out of `workspaceSwitch.figures`). Spider-Man: `figures: "sprites"`.
- Produces: `Figures` singleton: `dir: string`, `meta: var` (frames.json or null), `refresh()`; wraps one `SpriteSource` with `figures: Mode.resolved("figures") ?? ""`.
- Produces: `Settings.figureChance: real` (0..1, default 1; JSON key `figureChance`).

- [ ] **Step 1: Failing tests:** `test_workspaceSwitch` asserts `pack().figures === "sprites"` and `pack().workspaceSwitch.figures === undefined`; `test_figureChanceDefault` reads `core/Settings.qml` source and asserts it declares `property real figureChance: 1`.
- [ ] **Step 2: Run** — Expected: FAIL on both.
- [ ] **Step 3: Implement.** SwitchStage binds `packMeta`/`packDir` to `Figures` and calls `Figures.refresh()` where it called `figureSource.refresh()`. LookPage: rename the section "Switch animation" to **"Figure"** (mode-neutral: Iron Man reuses it); add a `SliderRow` "Shows up on panels" (0–1, step 0.05, shows as %), visible when a figure is built, bound to `Settings.figureChance`. Clamp reads: `Math.max(0, Math.min(1, Number(Settings.figureChance)))`, NaN → 1.
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat(figures): one figure source for every surface, and a chance setting`.

### Task 3: New sprite roles (fall, fire, cling, shot, burst)

**Files:**
- Modify: `modes/spiderman/sprites/packs.json`, `modes/spiderman/sprites/build.py`, `docs/modes/spiderman.md`
- Test: `tests/sprites_build_test.sh`

**Interfaces:**
- Produces in each skin's `frames.json`: `roles.fall` (string), `roles.fire` (list), `roles.cling` (string); top-level `shot: [names]`, `burst: [names]` (pack-level images copied as-is, like `tipEnd`; `[]` when the set has none).
- Values — cosmic: `fall: "Jumpfall"`, `fire: ["Power1start_00","Power1start_01","Power1_00","Power1_01"]`, `cling: "Webswing"`, `shot: PowerProjectileActive_00..05`, `burst: PowerProjectileDeath_00..08`. Luka: `fall: "row2_1"`, `fire: ["row2_6"]`, `cling: "row2_7"`, `shot: []`, `burst: []`.

- [ ] **Step 1: Failing test:** extend `sprites_build_test.sh`'s fixture folder with `Jumpfall.png`, the `Power1*` frames, `PowerProjectileActive_00.png` and `PowerProjectileDeath_00.png` stubs; assert the built `frames.json` has `roles.fall`, non-empty `shot` and `burst`, and the files exist; the sheet fixture asserts `shot == []`.
- [ ] **Step 2: Run** `bash tests/sprites_build_test.sh` — Expected: FAIL.
- [ ] **Step 3: Implement:** pack keys `shot`/`burst` in `packs.json` read by `build_folder` like `tipEnd` (missing files → skip the set's extras with a printed note, never abort); `write_skin` writes them into `frames.json`.
- [ ] **Step 4: Run** the test, then rebuild the user's figures: `uv run modes/spiderman/sprites/build.py` — Expected: `cosmic: 9 skin(s)`, `luka: 1 skin(s)`; `jq '.shot|length' ~/.local/share/vesta/sprites/cosmic/default/frames.json` → `6`.
- [ ] **Step 5: Commit** `feat(sprites): fall, fire, cling, projectile and burst frames`.

### Task 4: Surface seam: why it leaves, what hangs, new kinds, longer exits

**Files:**
- Modify: `core/Choreography.qml`, `core/ModeSurface.qml`, `core/ModeDef.qml`, `core/Linger.qml`, `core/lib/modes.js` (kinds comment), `modes/normal/ModePack.qml`, `components/settings/SettingsWindow.qml` (kind), `components/overview/AltTab.qml` (kind), `components/wallpaper/PickerWindow.qml` (kind), `docs/core.md`
- Test: `tests/tst_modes.qml`, `tests/tst_linger.qml`

**Interfaces:**
- Produces on `Choreography` and `ModeSurface`: `reason: string` (why it's leaving: `"clicked" | "cleared" | "timeout" | "closed" | ""`), `urgent: bool`, `body: Item` (the part that hangs; null = the whole target). Contract text gains: rotation of `target` is allowed.
- Produces kinds: `window` (Settings), `switcher` (Alt+Tab), `picker` (wallpaper picker). Normal maps all three to `fadeSlide`.
- Produces style tokens (via `Mode.style`): `fillScreen: bool` (full-screen views fill the screen under the bar; Normal false), `hangGap: int` (px between the bar and panels opening from it; Normal 0).
- Produces `ModeDef.lingerMs: int` (longest exit; Normal 300). `Linger.duration` defaults to `Mode.resolved("lingerMs") ?? 300` (explicit `duration:` still wins).

- [ ] **Step 1: Failing tests:** `test_normalDefinesNewKinds` — Normal pack's `choreographies` has `window`, `switcher`, `picker`; `test_normalTokens` — `style.fillScreen === false`, `style.hangGap === 0`, `lingerMs === 300`; `tst_linger` keeps passing with explicit duration.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.** ModeSurface passes `reason`/`urgent`/`body` with bindings in `onLoaded` like `anchorItem`.
- [ ] **Step 4: Run** — Expected: all pass; nothing changes on screen in Normal.
- [ ] **Step 5: Commit** `feat(modes): surfaces say why they leave and what hangs; new kinds`.

### Task 5: Room to draw: full-screen hosts with an input mask

**Files:**
- Create: `core/lib/place.js`
- Modify: `components/quicksettings/Panel.qml`, `components/notifications/HistoryPanel.qml`, `components/notifications/Popups.qml`, `components/settings/SettingsWindow.qml`, `components/osd/Osd.qml`, `components/sysmon/SysmonWindow.qml`
- Test: `tests/tst_place.qml` (new), `tests/tst_sysmon.qml`

**Interfaces:**
- Produces: `Place.rect(screenW, screenH, spec) -> {x, y, w, h}`, `spec = { top, bottom, left, right (bool), mt, mb, ml, mr (px), w, h }`, with layer-shell rules: anchored to one edge → margin from it; to both or neither on an axis → centred (both: stretched to fill minus margins when `w`/`h` is 0).
- Each listed window: anchors all four edges, `exclusionMode: ExclusionMode.Ignore`, its `ModeSurface` placed at `Place.rect(...)` with the same numbers it uses today; `mask: Region { item: <surface> }` while open, empty while closing. Quick settings and history add `Mode.style("hangGap") ?? 0` to their bar-side margin.
- Sysmon: when `Mode.style("fillScreen")`, its panel is the whole screen minus the bar (bar side from `Settings.barPosition`, height `Theme.barHeight` when the bar is installed), no rounded corners, scrim colour transparent; `ModeSurface.body` is the panel.

- [ ] **Step 1: Failing tests** (`tst_place.qml`): `test_topRight` (1920×1080, top+right, mt 44, mr 12, 360×500 → x 1548, y 44); `test_centred` (no anchors, 760×520 → x 580, y 280); `test_bottomCentre` (bottom, mb 80, 380×64 → x 770, y 936); `test_bothEdgesStretch` (left+right, w 0 → x ml, w 1920−ml−mr). Sysmon: `test_fillPanelRect` for the pure helper that gives the panel rect (fill vs inset, bar top/bottom/none). **RF4**: `test_bottomBarHangGap` — bottom bar, hangGap 24 → quick settings rect bottom edge = 1080 − barHeight − 24 − 4.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.** Keep each window's other behaviour as it is (focus grab, keyboard focus, Esc).
- [ ] **Step 4: Run** tests, then install (`./install.sh --no-deps`, restart cleanly) and check **in Normal** that quick settings, history, Settings, OSD, popups and sysmon sit exactly where they did and click-outside still closes them.
- [ ] **Step 5: Commit** `refactor(windows): panels drawn in full-screen layers with an input mask`.

### Task 6: Notifications say why they left

**Files:**
- Modify: `services/lib/notifs.js`, `services/Notifs.qml`, `components/notifications/Popups.qml`
- Test: `tests/tst_notifs.qml`

**Interfaces:**
- Produces: `N.leave(map, key, reason) -> map` (copy; the first reason for a key wins); `Notifs.leftBy: var` (key → reason); `invoke`/`dismiss` → `"clicked"`, `hide`/`dismissLatest` → `"timeout"`, `clearHistory` → `"cleared"` for every live popup, a notification closed by its app → `"closed"`. Set before `unpop`. A re-popped key (`pop`) clears its reason.
- Popups delegate: `reason: Notifs.leftBy[key] ?? ""`, `urgent: Notifs.isCritical(modelData)`.

- [ ] **Step 1: Failing tests:** `test_leaveFirstReasonWins`, `test_leaveCopies` (input map unchanged).
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat(notifs): popups know why they left`.

### Task 7: SpriteChoreography: moves for one surface

**Files:**
- Create: `core/SpriteChoreography.qml`
- Modify: `core/SpriteMove.qml` (document the surface context and `target`), `docs/core.md`
- Test: `tests/tst_spritechoreo.qml` (new)

**Interfaces:**
- Consumes: `Sp.advance`, `SpriteLayer`, `Figures`, `Settings.figureChance`, Choreography's `reason/urgent/body/speed`.
- Produces `SpriteChoreography` (root `Choreography`):
  - `enterSequence: list<Component>`, `exitSequence: list<Component>`, `function exitFor(reason) -> list` (default `exitSequence`); `allowFigure: bool` (default true).
  - Surface context `c`: `w, h` (screen), `rest: {x, y, w, h}` (the surface's place on screen, read fresh each step), `body` (body rect, = rest without one), `side` (−1 or 1: the side facing the screen centre), `figure: bool` (rolled once per entrance: `allowFigure && meta !== null && (urgent || Math.random() < chance)`), `reason`, `urgent`, `t0`, `start`, `scale`, `roles`, `tip`, `tipEnd`, `shot`, `burst`, `metric(n)`.
  - Pose `target: { dx, dy, angle, px, py }` is applied to `target` each step (offset from rest, rotation in radians about `px, py` in target coords); target visible from the first enter step, invisible once the exit's last move ends.
  - After the enter list ends, the last pose is held (no clock running). `shown` flipping mid-sequence starts the other list from the current pose. Clock is a `NumberAnimation` divided by `speed`.
  - `busy: bool` while anything is drawn.

- [ ] **Step 1: Failing tests** with stub moves and a stub target Item:
  - `test_holdsAfterEnter` (after enter ends, `pose` keeps the last value, target visible);
  - `test_exitHidesAtEnd`;
  - **RF1** `test_reverseMidEnter` (shown false halfway → exit's first `c.start` is the current pose, target never jumps to rest);
  - `test_exitForReason` (a subclass returning a different list for `"clicked"` plays it);
  - `test_targetApplied` (pose `target.dy = -40` → target.y = −40);
  - `test_noFigureWithoutMeta` (`c.figure === false` when `Figures.meta` is null);
  - `test_chanceZero` (chance 0, not urgent → false; urgent → true when meta exists).
- [ ] **Step 2: Run** — Expected: FAIL (`SpriteChoreography` missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat(core): sprite choreographies for panels and popups`.

### Task 8: Small panels hang from a strand (Hang)

**Files:**
- Create: `modes/spiderman/lib/tether.js`, `modes/spiderman/hang/{Hang,DropIn,PullIn,Strand,Yank,ReelUp}.qml`, `modes/spiderman/hang/qmldir`
- Modify: `modes/spiderman/ModePack.qml` (choreographies, `lingerMs: 1200`, style `hangGap: 24`)
- Test: `tests/tst_tether.qml` (new), `tests/tst_spiderman.qml`

**Interfaces:**
- Produces `tether.js`: `bounce(p) -> real` (0→1 with one overshoot ≈ 1.12 near p 0.6, ends exactly 1); `strandTop(rest) -> {x, y}` (`{ x: rest.x + rest.w / 2, y: 0 }`, always the screen top).
- `Hang` (SpriteChoreography): enter `[DropIn, PullIn]`, exit `[Yank]`; `allowFigure` property. Pack: `panel`, `spotlight` → `Hang {}`; `osd`, `switcher` → `Hang { allowFigure: false }`.
- Timings (ms): DropIn 300 (0 without figure: then PullIn shoots the strand), PullIn 450 (target dy from −(rest.y + rest.h) to 0 on `bounce`), Yank 320 (hand/figure at the top with figure, strand reels the panel up, target dy to −(rest.y + rest.h + 20)).
- Every pose while shown: `lines: [{ from: strandTop(rest), to: {rest centre-top + target offset} }]`.

- [ ] **Step 1: Failing tests:** `test_bounceOvershootsOnce`, `test_strandTopIsScreenTop` (rest y 900 → y 0); pack test `test_choreographiesForEveryKind` (`panel`, `spotlight`, `osd`, `switcher`, `window`, `sysmon`, `popup` defined; `picker` undefined → Normal's); moves with a stub ctx: `test_dropInWindupWithFigure` (end − t0 = 300), `test_dropInSkippedWithout` (0), `test_strandStaysOnPanel` (at several t in PullIn, `lines[0].to.y === rest.y + target.dy`). **RF2** `test_osdUpdateKeepsHold`: a Hang held after enter, `shown` stays true while the target's content changes → no new sequence, `pose` unchanged.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.** Frames: DropIn `roles.fall` falling from y −h to above the panel; PullIn `roles.fire` then off the bottom of the screen fast; Yank shows only his hand when `c.figure` (the top 40% of `roles.cling`, cut by placing him above the screen edge). Fallbacks: missing roles → `flip[0]`, `shoot`, `swing[0]`.
- [ ] **Step 4: Run** tests; install, restart, and in Spider-Man mode open/close quick settings, history, a specials menu, the spotlight, Alt+Tab and change volume (key/focus checks per kill-test safety).
- [ ] **Step 5: Commit** `feat(spiderman): small panels hang from a strand`.

### Task 9: Settings on two webs, the system monitor in cobwebs

**Files:**
- Create: `modes/spiderman/hang/{Pinned,PinDrop,SwingOff,Cobwebbed,FallWith,CornerShots,Cobweb}.qml`
- Modify: `modes/spiderman/lib/tether.js`, `modes/spiderman/ModePack.qml` (`window` → Pinned, `sysmon` → Cobwebbed, style `fillScreen: true`)
- Test: `tests/tst_tether.qml`

**Interfaces:**
- Produces `tether.js`: `hangAngle(w, h, pivot: "left"|"right") -> radians` — the angle at which a w×h panel hung by one top corner rests (pivot right: `Math.atan(h / w) - Math.PI / 2`, negative = anticlockwise; pivot left: the mirror, positive); `swingOff(p, w, h, pivot) -> { angle, dy }` — swings past `hangAngle` by ~7°, settles, then falls (`dy` grows to beyond the screen by p = 1).
- `Pinned`: enter `[PinDrop]` (600 ms, `bounce`, two lines from the panel's top corners to `{x: 0 | w, y: barBottom}` where `barBottom = Theme.barHeight` with a top bar else 0), exit `[SwingOff]` (1000 ms: the left web snaps, it swings on the right one, then falls). `allowFigure: false` (spec: no Spidey for centred panels).
- `Cobwebbed`: enter `[FallWith, CornerShots]` — FallWith 350 ms (panel and, with figure, `roles.fall` drop together), CornerShots 450 ms (figure fires `roles.fire` at both top corners of `body`; `shot` frames fly as splats, `burst` frames play on impact, then `Cobweb` grows in, `t` 0→1); without figure or without `shot`, the cobwebs splat straight in. Exit `[SwingOff]` on `body`.
- `Cobweb.qml`: a vector cobweb (QtQuick.Shapes): radial strands + 3 sagging rings, ink-free white `#f2f2f2`, `size` ~ 70 px × screen h/1080, `corner: "tl"|"tr"`, grows with `t`. Pose field `cobwebs: [{x, y, corner, t}]`, drawn by Cobwebbed only.

- [ ] **Step 1: Failing tests:** `test_hangAngleWithGravity` (pivot right, 760×520 → −0.940 rad ±0.01, and the panel's free bottom-left corner ends **below** the pivot: rotated `(-w, h)` has y > 0); `test_swingOffFallsOffScreen` (p 1 → dy > screen h); `test_swingOffOvershoots` (min angle < hangAngle at some p in 0.4–0.7, pivot right); `test_cornerShotsWithoutShotFrames` (**RF5**: ctx with `shot: []`, figure true → poses have cobwebs and no splat names from `shot`, no exceptions); `test_pinDropWebsReachEdges` (lines end at x 0 and x w).
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** tests; install, restart; open and close Settings and the system monitor in Spider-Man mode, with chance 1 and 0, Cosmic and Luka.
- [ ] **Step 5: Commit** `feat(spiderman): Settings on two webs, the system monitor in cobwebs`.

### Task 10: Notification bubbles: shot down, flicked, reeled, Spidey on urgent ones

**Files:**
- Create: `modes/spiderman/hang/{Bubble,ShotDown,Cling,Flick}.qml`
- Modify: `modes/spiderman/lib/tether.js`, `modes/spiderman/ModePack.qml` (`popup` → Bubble)
- Test: `tests/tst_tether.qml`

**Interfaces:**
- Produces `tether.js`: `flick(p, side) -> { dx, dy, angle, stretch }` — 0–0.35 the web stretches (bubble pulled 30 px toward its strand), then snaps; the bubble flies away from the screen centre (`-side`) and up, turning up to 0.6 rad, off screen by p = 1.
- `Bubble`: enter `[ShotDown]` (380 ms: strand shoots from the top to the bubble's top centre, bubble drops in on `bounce`), plus `Cling` held while shown when `c.urgent && c.figure` (figure `roles.cling` beside the bubble on its `side`, turned to cling to its edge). `exitFor("clicked" | "cleared")` → `[Flick]` (420 ms; with an urgent Spidey he leaps off with it); else → `[ReelUp]` (Task 8's, 260 ms). Never figure on non-urgent bubbles (`allowFigure: false` unless urgent).
- **RF3:** the strand's bottom end is computed from `rest` each step, so a bubble that reflows keeps its strand.

- [ ] **Step 1: Failing tests:** `test_flickStretchesThenFlies` (dx toward centre at p 0.2, away and off screen at p 1); `test_bubbleExitByReason` (`exitFor("clicked")` is the flick list, `"timeout"`/`"closed"` the reel list); `test_strandFollowsReflow` (RF3: rest.y changes between steps of the held pose → `lines[0].to.y` follows); `test_clingOnlyUrgent`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** tests; install, restart; `notify-send` a normal and a `-u critical` notification, left-click one, right-click one, let one time out, use "clear all".
- [ ] **Step 5: Commit** `feat(spiderman): notification bubbles hang, flick and reel`.

### Task 11: Docs and hand-off

**Files:** `docs/modes/spiderman.md`, `docs/core.md`, `docs/components/settings.md`

- [ ] **Step 1:** Document the new choreographies, the chance setting, `fillScreen`/`hangGap`/`lingerMs`, `figures`, and how another mode (Iron Man) adds its own sequences.
- [ ] **Step 2:** `scripts/test.sh 2>&1 | tail -3` — Expected: all pass.
- [ ] **Step 3: Commit** `docs: Spider-Man tethers, cobwebs and bubbles`.
