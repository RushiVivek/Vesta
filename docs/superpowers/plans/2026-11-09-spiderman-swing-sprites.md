# Spider-Man side-scroller swing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the first-person arm with a small pixel-art Spider-Man who runs, fires the sprite set's own web at the seam, swings across the switch, lands and disappears; figure set, skin and size are settings; quick presses chain.

**Architecture (revised: each animation is its own component, reusable by other modes, e.g. Iron Man):** a mode-neutral sprite engine in core — `SpritePack` (loads `index.json`/`frames.json`, picks figure and skin from Settings), `SpriteFigure` (draws one frame: scale, mirror, rotation about the hand), `SpriteStrip` (tiles a texture along a line: a web, a thruster trail), `SpriteMove` (base for one animation: when it ends and what the figure looks like at a moment), and `SpriteSwitch` (a `SwitchOverlay` that plays a mode's `lead` and `chain` lists of moves, keeps the seam and camera maths, chains quick presses and emits `fired` at the end of the move marked `fires`). Spider-Man supplies only its moves (`modes/spiderman/moves/`: RunIn, WebShot, WebSwing, LetGo, Land) and the pendulum/flight maths (`modes/spiderman/lib/swing.js`). Round 3's plumbing stays (rerouted binds, `WorkspaceLead`, `SwitchStage`, Hyprland's slide). The art is never in the repo: `modes/spiderman/sprites/build.py` turns the user's downloaded sheets into ready frames plus `frames.json` (sizes, hand points) under `$XDG_DATA_HOME/vesta/sprites/<pack>/<skin>/`, with an `index.json` listing packs and skins. `Swing.qml` (rewritten) reads the chosen pack and draws it; the motion is pure functions in `modes/spiderman/lib/swing.js`. Without the art, only the web plays.

**Tech Stack:** QML (Qt 6, FrameAnimation), Python + Pillow via `uv run` (PEP 723 script deps), qmltestrunner, bash.

**Spec:** `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md` ("Workspace switch (side-scroller figure …)"). Reference: the scratchpad mock 3 (`index.src.html`), whose motion code this ports.

## Global Constraints

- Timing: run-in 300 ms + shot 70 ms = windup, then `fired()`; slide 500 ms on `[0.5, 0, 0.3, 1.12]`; let go at halfway; land at slide end; hold 300 ms; fade 200 ms. Quick-chain shot 60 ms. Every duration ÷ Motion speed.
- 1× size = the set's standing frame ≈ 130 px tall; sizes 1, 1.5, 2.
- No sprite art, sheet, or derived frame in git; only descriptions, the build script and test fixtures made by the test itself.
- Settings/Look stays mode-neutral: it shows the "Switch animation" rows when `WorkspaceLead.spec?.figures` is set, never by mode name.
- The `SwitchOverlay` contract holds: `lead` emits `fired` exactly once; `follow` never does.
- Test command: `scripts/test.sh`. Install `./install.sh --no-deps`; clean restart (kill the old pid, check `pgrep -af 'quickshell|^qs '`).

## Review Focus

1. **Art folder missing or half-built** (fresh install; a skin folder without `frames.json`): the switch still fires on time and the web alone plays. → Task 4 `test_noArtStillFires`.
2. **Settings name a pack or skin that isn't there** (deleted folder, typo in settings.json): falls back to the index's first pack / that pack's first skin. → Task 2 `test_pickFigure`.
3. **Chain in the opposite direction mid-flight**: he starts the new swing from where he is, not from the run-in spot, and the new seam is on the other side. → Task 3 `test_chainOpposite`.
4. **Low anchor or big size**: his feet never go below the bottom edge during the swing. → Task 3 `test_swingStaysAboveGround`.
5. **Rebuilding the art while the shell runs**: the overlay picks up the new `index.json`/frames on the next switch without a restart. → Task 4 live check.

---

### Task 1: The sprite builder

**Files:**
- Create: `modes/spiderman/sprites/packs.json`, `modes/spiderman/sprites/build.py`, `tests/sprites_build_test.sh`
- Modify: `.gitignore` (nothing new needed if output stays outside the repo; check), `docs/modes/spiderman.md`

**Interfaces:**
- Produces: `uv run modes/spiderman/sprites/build.py [--pictures DIR] [--out DIR]` (defaults `~/Pictures`, `${XDG_DATA_HOME:-~/.local/share}/vesta/sprites`). Writes `<out>/<pack>/<skin>/<frame>.png`, `<out>/<pack>/<skin>/frames.json` = `{ frames: { name: { w, h, hx, hy } }, roles: { run: [..], shoot, swing: [..], flip: [..], land: [..], stand }, rotate: bool, web: "web", tip: name|null, tipEnd: [..] }`, and `<out>/index.json` = `{ packs: [{ id, name, skins: [{ id, name }] }] }`. A pack whose source isn't found is skipped with a message; exit 0 if at least one pack built, else 1.
- `packs.json`: `cosmic` (source: the folder matching `*Marvel Cosmic Invasion*/**/Spider-Man/`; skins = its `NN [Name]` folders except `00 [Placeholder]`, id = lower-cased name, name = the bracket text; frames by file name: run `Sprint_00..07`, shoot `Jump`, swing `Webswing`, flip `Jumpapex_00..04`, land `Land_00..03`, stand `Idle_00`; web = `Web.png` rotated 90° and trimmed; tip `Webtip`; tipEnd `Webtipend_00..06`; rotate true) and `luka` (source: the file matching `*Spider-Man Characters - Spider-Man.png`; background `83,82,82`; rows cut by empty columns: run y 386–450, row2 y 135–185, row1 y 80–125, row3 y 195–245; run `row6_0..5`, shoot `row2_6`, swing `row2_7`, flip `row2_1..4`, land `row1_2`,`row1_1`, stand `row1_0`, web `row3_9`; rotate true; skins: `default` plus one per alternate palette figure at the sheet's bottom right, made by mapping each colour of the default idle figure to the same pixel of the alt figure).
- Hand point = topmost saturated red pixel of the cropped figure; figures are cropped to their saturated pixels + 2 px, with stray low-saturation pixels away from the body dropped (the mock's `fig.py` rules).

- [ ] **Step 1: Write the failing test** `tests/sprites_build_test.sh`: makes a temp `Pictures` with a fake Cosmic folder (`Fake Marvel Cosmic Invasion/x/Spider-Man/01 [Default]/` + `02 [Red]/` holding 64×64 PNGs drawn with `magick` for every frame name in the cosmic pack, plus `Web.png`, `Webtip.png`, `Webtipend_00..06.png` beside the skin folders), runs the builder with `--pictures` and `--out` in temp dirs, and asserts: exit 0; `index.json` lists pack `cosmic` with skins `default` and `red`; `cosmic/default/frames.json` has `roles.run` of length 8, `frames.Webswing.hx` a number, `rotate` true; `cosmic/red/Sprint_00.png` exists; luka is skipped (message contains `luka`). Second run with an empty `--pictures` → exit 1.
- [ ] **Step 2: Run** `bash tests/sprites_build_test.sh` → FAIL (no builder).
- [ ] **Step 3: Implement** `packs.json` and `build.py` (PEP 723 header with `pillow`).
- [ ] **Step 4: Run** the test → `sprites_build: ok`; then `scripts/test.sh` green.
- [ ] **Step 5: Run on the user's files:** `uv run modes/spiderman/sprites/build.py`; expect cosmic with 9 skins and luka with 6 skins in `~/.local/share/vesta/sprites/index.json`; make a contact sheet of one skin per pack and look at it.
- [ ] **Step 6: Docs** `docs/modes/spiderman.md`: "The swing's figures" (where to get the sheets, the build command, where the frames go, never in git). **Commit** `feat(spiderman): build the swing's figures from local sprite sheets`.

### Task 2: Settings: figure, skin, size

As planned above, except `pickFigure` lives in `core/lib/sprites.js` (the sprite seam's rules) and its test in `tests/tst_sprites.qml`. Settings keys `switchFigure`, `switchSkin`, `switchSize`; `Paths.dataDir`; LookPage "Switch animation" rows shown when `WorkspaceLead.spec?.figures` is set and the index lists a pack. Commit `feat(settings): switch animation figure, skin and size`.

### Task 3: The sprite engine (core, mode-neutral)

**Files:** Create `core/SpritePack.qml`, `core/SpriteFigure.qml`, `core/SpriteStrip.qml`, `core/SpriteMove.qml`, `core/SpriteSwitch.qml`, `core/lib/sprites.js`; modify `tests/stubs/qs/core/qmldir`, `docs/core.md`; test `tests/tst_sprites.qml`.

**Interfaces:**
- `sprites.js`: `pickFigure(index, figure, skin)` (Task 2); `bezier(curve, x)`; `seamX(dir, target, cam, w)` = `(target − cam + (dir > 0 ? 0 : 1))·w`; `frameAt(names, progress)` = the name at `floor(progress·n)` clamped; `scaleFor(standH, size, h)` = `max(0.5, round(130·size·(h/1080)/standH·4)/4)`.
- `SpritePack { root: string }`: `ready`, `pack`, `skin`, `frames` (`frames.json` object), `url(name)`, `metric(name)` → `{w,h,hx,hy}`, `reload()` (re-reads index + frames, picking with Settings).
- `SpriteMove` (QtObject): `property bool fires`; `function end(c): real` (ms in the segment when it ends; default `c.t0 + duration / 1`); `function pose(c, t0, t): Pose` where `c` = `{ w, h, dir, ground, seam(t), tSlide, slide, start: Pose|null (pose at this move's start), quick, scale, pack }` and `Pose = { role, progress, by: "hand"|"feet", x, y, angle, alpha, strip: {from,to,alpha}|null, splat: {name,x,y}|null, word: {text,x,y,t}|null }`.
- `SpriteSwitch` (root `SwitchOverlay`): `property string figures` (folder under `Paths.dataDir`); `property list<Component> lead`, `chain`; `property url fallbackStrip`; `readonly property var pose` (current, for tests); a FrameAnimation clock (`× speed`). `lead(d)`: reload pack, segment `{dir, quick:false, cam:0, target:d}`, play `lead`; `follow(d)`: if busy, a chained segment from the current pose (`quick:true`, `target += d`, `cam` continuous) playing `chain`; else a fresh quick segment playing `chain` with `start: null`. `tSlide` = end of the `fires` move (0 when quick: the switch is already out). `fired()` once at the end of a `fires` move in a non-quick segment, also if a new lead replaces one still winding up. `busy` false after the last move ends.
- Drawing: one `SpriteFigure`, one `SpriteStrip` (pack's `web` tile, or `fallbackStrip`), one splat `Image`, one word `Text` (Theme title font, ink drop) — all driven by `pose`.

- [ ] **Step 1: Failing tests** (`tst_sprites.qml`): pure — `test_pickFigure`, `test_seamX`, `test_frameAt`, `test_scaleFor`; engine with two inline test moves (A: 100 ms, `fires`; B: 200 ms) and `figures` pointing at a missing folder — `test_leadFiresOnceAtFiresMove` (fired between 90 and 200 ms, once), `test_followNeverFires`, `test_busyEndsAfterLastMove` (busy false by 400 ms), `test_chainRestartsFromPose` (lead, follow(-1) at 150 ms → busy past 300, the chain's first move gets `start` equal to the pose at 150 ms), `test_newLeadFlushesWindup` (lead, lead again at 50 ms → fired count 1 by 60 ms, 2 by 200 ms).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** `scripts/test.sh` → green. **Commit** `feat(core): sprite engine for switch animations`.

### Task 4: Spider-Man's moves

**Files:** Create `modes/spiderman/moves/RunIn.qml`, `WebShot.qml`, `WebSwing.qml`, `LetGo.qml`, `Land.qml`, `modes/spiderman/moves/qmldir`, `modes/spiderman/lib/swing.js`, `modes/spiderman/art/web.png`; rewrite `modes/spiderman/Swing.qml` as a `SpriteSwitch` with `figures: "sprites"`, `lead: [RunIn, WebShot{fires}, WebSwing, LetGo, Land]`, `chain: [WebShot{quick}, WebSwing, LetGo, Land]`; delete `SwingArm.qml`, `SwingWeb.qml`, `art/swing/`; modify `ModePack.qml` (`figures: "sprites"`), `qmldir`, `docs/modes/spiderman.md`; tests `tests/tst_swingmotion.qml` (swing.js) and `tests/tst_spiderman.qml`.

**Interfaces:** `swing.js`: `runX(dir, w, u)`; `pendulum(start, anchor, v, hangBelow, ground)` → `{x, y, angle}` (from the start's angle to −0.7 of it, radius reeled to 65 %, y clamped to `ground − hangBelow`); `flight(rel, landX, tRel, tLand, t, g, handAtLand)` → `{x, y}`. Timing and positions as in the Global Constraints and the mock (anchor y 0.1·h, land x `w/2 + dir·0.06w`, the windup 300 + 70 ms, chain shot 60 ms, land hold 300 + fade 200 ms).

- [ ] **Step 1: Failing tests:** `test_swingStaysAboveGround`, `test_landsAtSlideEnd`, `test_chainOpposite` (pendulum starting from a given hand on the other side), `test_runX`; `tst_spiderman`: `test_workspaceSwitchFigures`, `test_leadFiresOnce` (≤ 450 ms), `test_fastSpeedFiresSooner` (speed 2 ≤ 230 ms), `test_followNeverFires`, `test_noArtStillFires` (pose has a strip during the swing).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**; fallback web tile with `magick -size 3x8 xc:none -fill '#0b0b0f' -draw 'rectangle 0,0 2,7' -fill '#f2f2f2' -draw 'line 1,0 1,7' modes/spiderman/art/web.png`. **Step 4: Run** → green.
- [ ] **Step 5: Live** (as before: cosmic default/black, luka, chain, Look rows, no-art fallback). **Step 6: Docs** — `docs/modes/spiderman.md` (the swing, its moves, adding a move), `docs/core.md` (the sprite engine: how another mode, e.g. Iron Man, plugs in its own moves). **Commit** `feat(spiderman): the side-scroller swing as moves`.
