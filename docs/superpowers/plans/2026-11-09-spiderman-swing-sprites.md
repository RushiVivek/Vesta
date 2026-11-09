# Spider-Man side-scroller swing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the first-person arm with a small pixel-art Spider-Man who runs, fires the sprite set's own web at the seam, swings across the switch, lands and disappears; figure set, skin and size are settings; quick presses chain.

**Architecture:** Round 3's plumbing stays (rerouted binds, `WorkspaceLead`, `SwitchStage`, Hyprland's slide). The art is never in the repo: `modes/spiderman/sprites/build.py` turns the user's downloaded sheets into ready frames plus `frames.json` (sizes, hand points) under `$XDG_DATA_HOME/vesta/sprites/<pack>/<skin>/`, with an `index.json` listing packs and skins. `Swing.qml` (rewritten) reads the chosen pack and draws it; the motion is pure functions in `modes/spiderman/lib/swing.js`. Without the art, only the web plays.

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

**Files:**
- Modify: `core/Settings.qml`, `core/Paths.qml`, `core/ModeDef.qml` (doc of `workspaceSwitch.figures`), `components/settings/LookPage.qml`, `docs/core.md`, `docs/components/settings.md`
- Create: `modes/spiderman/lib/figures.js`? — no: the pick rule goes in `core/lib/lead.js` (it's the seam's).
- Test: `tests/tst_lead.qml`

**Interfaces:**
- `Settings.switchFigure: string` (default `""`), `Settings.switchSkin: string` (`""`), `Settings.switchSize: real` (1).
- `Paths.dataDir` = `${XDG_DATA_HOME:-~/.local/share}/vesta`.
- `workspaceSwitch.figures`: folder name under `Paths.dataDir` holding `index.json` (Spider-Man: `"sprites"`); absent = no figure rows.
- `L.pickFigure(index: object|null, figure: string, skin: string): { pack: string, skin: string } | null` — the named pack if listed else the first; the named skin if that pack lists it else its first; null when the index has no packs.
- LookPage: a "Switch animation" Section with ChoiceRows Figure, Skin (of the picked pack), Size (`1×`, `1.5×`, `2×`), shown only when `WorkspaceLead.spec?.figures` is set and the index lists a pack; reads `index.json` with a watched FileView.

- [ ] **Step 1: Failing tests** `test_pickFigure`: index `{packs:[{id:"cosmic",skins:[{id:"default"},{id:"red"}]},{id:"luka",skins:[{id:"default"}]}]}` → `("luka","x")` = `{pack:"luka",skin:"default"}`; `("gone","red")` = `{pack:"cosmic",skin:"red"}`; `("","")` = `{pack:"cosmic",skin:"default"}`; `null` index or `{packs:[]}` → null.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → green.
- [ ] **Step 5: Docs** (settings keys, Paths.dataDir, the Look rows). **Commit** `feat(settings): switch animation figure, skin and size`.

### Task 3: The motion (`modes/spiderman/lib/swing.js`)

**Files:** Create `modes/spiderman/lib/swing.js`; Test `tests/tst_swingmotion.qml`.

**Interfaces** (all positions in screen px; `dir` ±1; times ms at speed 1; the caller divides by Motion speed by scaling its clock):
- `T = { run: 300, shot: 70, quickShot: 60, slide: 500, land: 300, fade: 200 }`, `CURVE = [0.5, 0, 0.3, 1.12]`.
- `bezier(x: real): real` on `CURVE`.
- `start(press: { dir, quick, hand|null, cam, target }, w, h): Seg` — a segment; `quick` with a `hand` starts from it; `tSlide` = 0 when quick else `run + shot`.
- `at(seg, t, fig: { standH, hangBelow, flipH }, w, h): State` where `State = { phase: "run"|"shot"|"swing"|"fly"|"land"|"done", cam, hand: {x,y}, feet: {x,y}|null, anchor: {x,y}, web: { from, to, alpha }|null, frameIndex: real (0..1 progress within the phase), angle (radians, for rotating sets), thwip: real (-1 = none), splat: "tip"|"end"|null, splatT, alpha }`. Ground = `h - 26·(h/540)`, anchor y = `0.1·h`, run from `w/2 − dir·0.32w` to `w/2 − dir·0.04w`, land at `w/2 + dir·0.06w`; pendulum from the hand's angle to −0.7 of it, radius reeled to 65 %; hand y never below `ground − hangBelow`; flight is ballistic (g = 2400 px/s² scaled by h/540) landing at `tSlide + slide`; the seam is `(target − cam + (dir > 0 ? 0 : 1))·w` (the mock's rules).
- `chain(prev: State, dir, seg): Seg` — next segment for a quick press: `quick: true`, `hand` from `prev`, `cam` from `prev.cam`, `target = seg.target + dir`.

- [ ] **Step 1: Failing tests:** `test_leadTimeline` (phase at t=100 is run, 330 shot, 500 swing, 700 fly, 900 land, 1400 done for w=1920,h=1080); `test_swingStaysAboveGround` (every 10 ms of the swing, `hand.y ≤ ground − hangBelow`, with hangBelow 300); `test_landsAtSlideEnd` (at t = tSlide+slide, phase is land and `feet.x` ≈ landX within 1 px); `test_chainOpposite` (a lead right, at t=600 chain left: the new segment's swing starts with `hand` equal to the old state's hand, its seam is at `(target − cam + 1)·w` and its phase at +10 ms is shot with no thwip); `test_chainSame` (target goes +2, cam continuous); `test_followFromIdle` (quick with no hand: starts mid-air, no run, no thwip).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (port the mock). **Step 4: Run** → green. **Commit** `feat(spiderman): swing motion as pure functions`.

### Task 4: `Swing.qml`, the sprite overlay

**Files:**
- Rewrite: `modes/spiderman/Swing.qml`
- Delete: `modes/spiderman/SwingArm.qml`, `modes/spiderman/SwingWeb.qml`, `modes/spiderman/art/swing/`
- Create: `modes/spiderman/art/web.png` (an original 3×8 ink web strand for the no-art fallback, made by the test-free `magick` command in the step)
- Modify: `modes/spiderman/ModePack.qml` (`workspaceSwitch.figures: "sprites"`), `modes/spiderman/qmldir`, `docs/modes/spiderman.md`
- Test: `tests/tst_spiderman.qml`

**Interfaces:**
- Consumes: `SwitchOverlay` (dir, curve, ms, speed, busy, fired, lead, follow), `L.pickFigure`, `swing.js`, `Settings.switch*`, `Paths.dataDir`.
- `Swing` properties for tests: `artDir: string` (default `Paths.dataDir + "/sprites"`), read-only `state` (the last `S.at` result).
- Drawing: a FrameAnimation advances a clock by `frameTime·1000·speed` while busy; the figure is an `Image` (smooth false, mirrored for dir < 0, rotated by `state.angle` when the pack rotates); the web is an `Image` with `fillMode: Image.TileVertically`, width = tile width × scale, height = web length, rotated from hand to anchor; the splat is `tip` while held, `tipEnd[i]` (40 ms each) after letting go; THWIP as now (leads only). Packs, skins and frames are re-read from `index.json`/`frames.json` at each `lead`/`follow` that starts from idle, so a rebuild or a settings change applies on the next switch.
- `follow` while busy = `chain` from the current state; from idle = a quick segment with no hand.

- [ ] **Step 1: Failing tests** (Swing built with `artDir` set to a temp folder the test fills, or a missing one): `test_leadFiresOnce` (fires once within 450 ms at speed 1; busy false within 2000 ms); `test_followNeverFires`; `test_noArtStillFires` (`artDir` missing → fires within 450 ms; `state.web` non-null during the swing); `test_chainKeepsBusy` (lead, then `follow(-1)` at 600 ms → busy stays true past 1200 ms, ends within 2600 ms, fired count 1); `test_workspaceSwitchFigures` (pack's `workspaceSwitch.figures === "sprites"`). Replace the arm tests (`test_fastSpeedFiresSooner` stays with 250 ms → the windup is 370 ms at 1× so at speed 2 within 230 ms).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement**; remove the arm files; the fallback web tile: `magick -size 3x8 xc:none -fill '#0b0b0f' -draw 'rectangle 0,0 2,7' -fill '#f2f2f2' -draw 'line 1,0 1,7' modes/spiderman/art/web.png`.
- [ ] **Step 4: Run** `scripts/test.sh` → green.
- [ ] **Step 5: Live:** install, clean restart, Spider-Man mode: `workspace go focus e+1`/`e-1` via the bind command through Hyprland's exec; screenshots mid-swing and at landing for cosmic default, cosmic black, luka; quick chain (two calls 200 ms apart, then opposite); Settings → Look shows the three rows; rename the sprites folder → web-only swing still switches; rename back.
- [ ] **Step 6: Docs** (`docs/modes/spiderman.md` "The web swing" rewritten for the figure; arm removed). **Commit** `feat(spiderman): the side-scroller swing`.
